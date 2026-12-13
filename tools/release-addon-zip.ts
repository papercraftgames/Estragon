/** Build read-only release candidates and attach via the dedicated release workflow. */
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
import { ROOT, gitDirty, gitHead, readJSON } from './compat-kit.ts';
import { extractAddonZip, packAddonZip, type ZipManifest } from './pack-addon-zip.ts';
import { tagVersion } from './package-version.ts';
import { PACKAGE, verifyRegistryProvenance, verifyRegistryTar } from './registry-package.ts';
import { releaseContext, REPOSITORY } from './release-context.ts';
import { assetIdentity, sdkCompatibility, sdkDescriptor, SDK_DESCRIPTOR } from './sdk-release-descriptor.ts';

const REMOTE = 'https://github.com/' + REPOSITORY + '.git';
const LEGACY_README_SOURCE = '3c1d975c0062678a8d471bfc5a928497eed8e36f';
type Release = {id: number; tag_name: string; draft: boolean; prerelease: boolean; published_at: string | null};
type Asset = {name: string; state: string; size: number; digest: string | null};
type Attachment = {name: string; size: number; digest: string; type: string};
type Payload = Attachment & {content: Buffer};

function git(...args: string[]): string {
    return execFileSync('git', args, {cwd: ROOT, encoding: 'utf8'}).trim();
}

function api<T>(endpoint: string, ...flags: string[]): T {
    return JSON.parse(execFileSync('gh', ['api', 'repos/' + REPOSITORY + endpoint, ...flags], {
        cwd: ROOT, encoding: 'utf8',
    })) as T;
}

function target(tag: string, eventRelease?: Release): {release: Release; source: string} {
    tagVersion(tag);
    const ref = 'refs/tags/' + tag;
    const refs = new Map(git('ls-remote', REMOTE, 'refs/heads/main', ref, ref + '^{}').split('\n')
        .map(line => line.split('\t').reverse() as [string, string]));
    const source = git('rev-parse', ref + '^{commit}');
    const main = refs.get('refs/heads/main');
    if (!main || (refs.get(ref + '^{}') ?? refs.get(ref)) !== source) throw Error('Local tag must match canonical GitHub tag');
    git('merge-base', '--is-ancestor', source, main);
    const release = api<Release>('/releases/tags/' + tag);
    if (release.tag_name !== tag || release.draft !== false || release.prerelease !== true || !release.published_at ||
        !Number.isSafeInteger(release.id) || release.id <= 0 ||
        (eventRelease && (eventRelease.id !== release.id || eventRelease.tag_name !== tag))) {
        throw Error('Published GitHub prerelease identity mismatch');
    }
    return {release, source};
}

function workflowTarget() {
    if (process.env.GITHUB_ACTIONS !== 'true' || process.env.GITHUB_REPOSITORY !== REPOSITORY ||
        process.env.GITHUB_SHA !== gitHead()) throw Error('Expected canonical Actions event checkout');
    const event = readJSON<{
        repository?: {full_name: string};
        inputs?: {tag?: string};
        release?: Release;
        action?: string;
    }>(process.env.GITHUB_EVENT_PATH!);
    if (event.repository?.full_name !== REPOSITORY) throw Error('Unexpected event repository');
    if (process.env.GITHUB_EVENT_NAME === 'workflow_dispatch' && process.env.GITHUB_REF === 'refs/heads/main') {
        const resolved = target(event.inputs?.tag ?? '');
        // GitHub dispatches from a branch snapshot. That snapshot must also
        // contain the target, even if main advanced after the dispatch.
        git('merge-base', '--is-ancestor', resolved.source, gitHead());
        return {...resolved, backfill: true};
    }
    if (process.env.GITHUB_EVENT_NAME !== 'release' || !event.release) throw Error('Expected prerelease or main dispatch');
    const resolved = target(event.release.tag_name, event.release);
    releaseContext(event, 'release', process.env.GITHUB_REF ?? '', '',
        {head: gitHead(), dirty: gitDirty()}, resolved.source);
    return {...resolved, backfill: false};
}

function taggedCompatibility(source: string, backfill: boolean) {
    const file = 'tools/sdk-compatibility.json';
    if (!git('ls-tree', '--name-only', source, '--', file)) {
        if (backfill) return undefined;
        throw Error('Release source is missing its reviewed SDK compatibility declaration');
    }
    return sdkCompatibility(JSON.parse(git('show', source + ':' + file)));
}

async function build(tag: string, source: string, output: string, backfill: boolean) {
    const compatibility = taggedCompatibility(source, backfill);
    if (!path.isAbsolute(output)) throw Error('Expected new absolute output directory');
    fs.mkdirSync(output);
    const scratch = fs.mkdtempSync(path.join(os.tmpdir(), 'estragon-zip-'));
    const tagged = path.join(scratch, 'source');
    const packed = path.join(scratch, 'packed');
    try {
        git('worktree', 'add', '--quiet', '--detach', tagged, source);
        const module = pathToFileURL(path.join(tagged, 'tools/pack-addon.ts')).href;
        const context = pathToFileURL(path.join(tagged, 'tools/release-context.ts')).href;
        // Run the tag's own reviewed packer. Its preview overlay is local and
        // derives the same payload version from the exact tag as npm publishing.
        execFileSync(process.execPath, ['--experimental-strip-types', '--input-type=module', '-e', `
            const {packAddon} = await import(process.argv[1]);
            const {releaseContext, REPOSITORY} = await import(process.argv[2]);
            const tag = process.argv[3];
            const overlay = releaseContext({repository:{full_name:REPOSITORY},inputs:{candidate_tag:tag}},
                'workflow_dispatch', 'refs/heads/main', tag);
            packAddon(process.argv[4], true, overlay);
        `, module, context, tag, packed], {
            cwd: tagged,
            env: {...process.env, GH_TOKEN: '', GITHUB_TOKEN: ''},
            stdio: 'inherit',
        });
        if (backfill) {
            const report = readJSON<{version: string; tarball: string; integrity: string; tarball_sha256: string}>(path.join(packed, 'package-manifest.json'));
            const metadata = await fetch('https://registry.npmjs.org/' + encodeURIComponent(PACKAGE) + '/' + report.version);
            if (!metadata.ok) throw Error('Exact npm version lookup failed');
            const {name, version, dist} = await metadata.json() as {
                name: string; version: string;
                dist?: {integrity: string; tarball: string; attestations?: {url: string}};
            };
            const url = 'https://registry.npmjs.org/' + PACKAGE + '/-/estragon-' + report.version + '.tgz';
            const attestations = 'https://registry.npmjs.org/-/npm/v1/attestations/' + encodeURIComponent(PACKAGE) + '@' + report.version;
            if (name !== PACKAGE || version !== report.version || dist?.integrity !== report.integrity ||
                dist.tarball !== url || decodeURIComponent(dist.attestations?.url ?? '') !== decodeURIComponent(attestations)) {
                throw Error('Published npm package differs from exact tag pack');
            }
            const [tar, provenance] = await Promise.all([fetch(url), fetch(attestations)]);
            if (!tar.ok || !provenance.ok) throw Error('Published npm tarball or provenance lookup failed');
            verifyRegistryTar(new Uint8Array(await tar.arrayBuffer()), report);
            verifyRegistryProvenance(await provenance.json(), {...report, tag, sourceHead: source});
            console.log('ZIP_REGISTRY_VERIFIED ' + report.tarball_sha256);
        }
        const readme = 'packages/estragon/ZIP-README.md';
        const readmeRoot = backfill && source === LEGACY_README_SOURCE ? ROOT : tagged;
        const manifest = packAddonZip(packed, output, tag, source, path.join(readmeRoot, readme));
        const extracted = path.join(scratch, 'extracted');
        fs.mkdirSync(extracted);
        extractAddonZip(output, manifest, extracted);
        const {descriptor} = releasePayload(output, tag, source, compatibility);
        if (descriptor) fs.writeFileSync(path.join(output, SDK_DESCRIPTOR), descriptor.content, {flag: 'wx'});
        console.log('ZIP_PACK_OK', manifest.filename, manifest.bytes, manifest.sha256, manifest.sourceHead);
        console.log(descriptor ? 'SDK_DESCRIPTOR_PACK_OK ' + descriptor.digest : 'SDK_DESCRIPTOR_LEGACY_ZIP_ONLY');
    } finally {
        if (fs.existsSync(tagged)) git('worktree', 'remove', '--force', tagged);
        fs.rmSync(scratch, {recursive: true, force: true});
    }
}

export function missingAttachments<T extends Attachment>(assets: Asset[], expected: T[]): T[] {
    return expected.filter(file => {
        const matches = assets.filter(asset => asset.name === file.name);
        if (matches.length === 0) return true;
        const [asset] = matches;
        if (matches.length !== 1 || asset!.digest !== file.digest || asset!.size !== file.size ||
            asset!.state !== 'uploaded') throw Error('Existing release asset is mismatched or incomplete: ' + file.name);
        return false;
    });
}

export function releasePayload(directory: string, tag: string, source: string, compatibility: unknown) {
    const manifest = readJSON<ZipManifest>(path.join(directory, 'zip-manifest.json'));
    const version = tagVersion(tag);
    const filename = 'estragon-' + version + '.zip';
    const zip = fs.readFileSync(path.join(directory, filename));
    const sidecar = fs.readFileSync(path.join(directory, filename + '.sha256'));
    const archive = assetIdentity(filename, zip);
    const checksum = assetIdentity(filename + '.sha256', sidecar);
    if (manifest.tag !== tag || manifest.sourceHead !== source || manifest.version !== version ||
        manifest.filename !== filename || manifest.bytes !== archive.bytes || manifest.sha256 !== archive.sha256 ||
        !sidecar.equals(Buffer.from(archive.sha256 + '  ' + filename + '\n'))) {
        throw Error('ZIP/checksum do not match the exact release build');
    }
    const payload = ({name, bytes, sha256}: ReturnType<typeof assetIdentity>, type: string, content: Buffer): Payload =>
        ({name, size: bytes, digest: 'sha256:' + sha256, type, content});
    const files = [payload(archive, 'application/zip', zip), payload(checksum, 'text/plain', sidecar)];
    if (compatibility === undefined) return {files, descriptor: undefined};
    const content = sdkDescriptor(tag, source, compatibility, archive, checksum);
    return {files, descriptor: payload(assetIdentity(SDK_DESCRIPTOR, content), 'application/json', content)};
}

export async function publishAttachments<T extends Attachment>(files: T[], descriptor: T | undefined,
    list: () => Asset[], upload: (file: T) => Promise<void>) {
    const existing = list();
    const missing = missingAttachments(existing, files);
    const needsDescriptor = descriptor && missingAttachments(existing, [descriptor]).length > 0;
    if ((!descriptor || missing.length > 0) && existing.some(asset => asset.name === SDK_DESCRIPTOR)) {
        throw Error('Existing SDK descriptor has no complete verified asset set');
    }
    for (const file of missing) await upload(file);
    const verified = missing.length > 0 ? list() : existing;
    if (missingAttachments(verified, files).length) throw Error('Expected ZIP/checksum missing after upload');
    if (descriptor && needsDescriptor) {
        if (missingAttachments(verified, [descriptor]).length) await upload(descriptor);
        if (missingAttachments(list(), [...files, descriptor]).length) {
            throw Error('Expected SDK release attachment missing after upload');
        }
    }
}

async function attach(directory: string, release: Release, source: string, backfill: boolean) {
    const token = process.env.GH_TOKEN;
    if (!token) throw Error('The attachment step requires its Actions token');
    const {files, descriptor} = releasePayload(directory, release.tag_name, source, taggedCompatibility(source, backfill));
    if (descriptor && !descriptor.content.equals(fs.readFileSync(path.join(directory, SDK_DESCRIPTOR)))) {
        throw Error('Staged SDK descriptor differs from exact release inputs');
    }
    const list = () => api<Asset[][]>('/releases/' + release.id + '/assets?per_page=100', '--paginate', '--slurp').flat();
    await publishAttachments(files, descriptor, list, async file => {
        const url = new URL('https://uploads.github.com/repos/' + REPOSITORY + '/releases/' + release.id + '/assets');
        url.searchParams.set('name', file.name);
        const response = await fetch(url, {
            method: 'POST',
            redirect: 'error',
            headers: {Authorization: 'Bearer ' + token, 'Content-Type': file.type, Accept: 'application/vnd.github+json'},
            body: new Uint8Array(file.content),
        });
        if (response.status !== 201) throw Error('GitHub upload failed for ' + file.name + ': ' + response.status);
    });
    console.log('ZIP_ATTACHMENTS_VERIFIED', release.tag_name, files[0]!.name);
    if (descriptor) console.log('SDK_DESCRIPTOR_ATTACHED', release.tag_name, descriptor.digest);
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
    const [command, output, tag, ...extra] = process.argv.slice(2);
    if (!output || extra.length) throw Error('Usage: release-addon-zip.ts preview ABSOLUTE_OUTPUT TAG | build ABSOLUTE_OUTPUT | attach ABSOLUTE_OUTPUT');
    if (command === 'preview' && tag) {
        const {source} = target(tag);
        await build(tag, source, output, true);
    } else if ((command === 'build' || command === 'attach') && !tag) {
        const {release, source, backfill} = workflowTarget();
        if (command === 'build') await build(release.tag_name, source, output, backfill);
        else await attach(output, release, source, backfill);
    } else {
        throw Error('Unknown ZIP release operation');
    }
}
