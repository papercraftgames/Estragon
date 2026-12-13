import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { test, type TestContext } from 'node:test';
import { sha256, writeJSON } from '../../tools/compat-kit.ts';
import { extractAddonZip, packAddonZip } from '../../tools/pack-addon-zip.ts';
import { releasePayload } from '../../tools/release-addon-zip.ts';
import { assetIdentity, sdkCompatibility, sdkDescriptor, SDK_DESCRIPTOR } from '../../tools/sdk-release-descriptor.ts';

const checkoutCompatibility = JSON.parse(fs.readFileSync(new URL('../../tools/sdk-compatibility.json', import.meta.url), 'utf8'));
// Disposable packer inputs. These identities are test fixtures.
const tag = 'v0.0.0-beta.100';
const commit = 'a'.repeat(40);

function pack(t: TestContext, releaseTag = tag) {
    const temp = fs.mkdtempSync(path.join(os.tmpdir(), 'sdk-descriptor-test-'));
    t.after(() => fs.rmSync(temp, {recursive: true, force: true}));
    const unpacked = path.join(temp, 'unpacked', 'package');
    const cfg = 'addons/estragon/editor/plugin.cfg';
    fs.mkdirSync(path.join(unpacked, path.dirname(cfg)), {recursive: true});
    fs.writeFileSync(path.join(unpacked, cfg), '[plugin]\nversion="' + releaseTag.slice(1) + '"\n');
    fs.writeFileSync(path.join(unpacked, 'LICENSE'), 'test license\n');
    const readme = path.join(temp, 'README.fixture');
    fs.writeFileSync(readme, 'test README\n');
    writeJSON(path.join(temp, 'package-manifest.json'), {
        sourceHead: commit, sourceDirty: false, version: releaseTag.slice(1), overlay: {tag: releaseTag},
        files: {[cfg]: sha256(path.join(unpacked, cfg)), LICENSE: sha256(path.join(unpacked, 'LICENSE'))},
    });
    const manifest = packAddonZip(temp, temp, releaseTag, commit, readme);
    return {temp, manifest};
}

test('descriptor uses the ordinary packed ZIP and sidecar and the same compatibility across tags', t => {
    for (const releaseTag of [tag, 'v0.0.0-beta.101']) {
        const {temp, manifest} = pack(t, releaseTag);
        const extracted = fs.mkdtempSync(path.join(temp, 'extract-'));
        extractAddonZip(temp, manifest, extracted);
        const {files, descriptor} = releasePayload(temp, releaseTag, commit, checkoutCompatibility);
        assert(descriptor);
        assert.equal(descriptor.name, SDK_DESCRIPTOR);
        assert.deepEqual(descriptor.content, releasePayload(temp, releaseTag, commit, {
            protocols: Object.fromEntries(Object.entries(checkoutCompatibility.protocols).reverse()),
            engines: checkoutCompatibility.engines,
        }).descriptor!.content);
        assert.deepEqual(JSON.parse(descriptor.content.toString('utf8')), {
            schema: 1, repository: 'papercraftgames/Estragon', tag: releaseTag, commit,
            version: releaseTag.slice(1),
            archive: {name: manifest.filename, bytes: manifest.bytes, sha256: manifest.sha256},
            checksum: {
                name: manifest.filename + '.sha256',
                bytes: fs.statSync(path.join(temp, manifest.filename + '.sha256')).size,
                sha256: sha256(path.join(temp, manifest.filename + '.sha256')),
            },
            compatibility: checkoutCompatibility,
        });
        assert.equal(descriptor.digest, 'sha256:' + assetIdentity(SDK_DESCRIPTOR, descriptor.content).sha256);
        assert.deepEqual(releasePayload(temp, releaseTag, commit, undefined), {files, descriptor: undefined});
    }
});

test('rejects inconsistent pack manifests and altered ZIP/checksum bytes', t => {
    const {temp, manifest} = pack(t);
    const read = () => releasePayload(temp, tag, commit, checkoutCompatibility);
    const receipt = path.join(temp, 'zip-manifest.json');
    for (const change of [
        {tag: 'v0.0.0-beta.101'}, {sourceHead: 'b'.repeat(40)}, {version: '0.0.0-beta.101'},
        {filename: 'other.zip'}, {bytes: manifest.bytes + 1}, {sha256: '0'.repeat(64)},
    ]) {
        writeJSON(receipt, {...manifest, ...change});
        assert.throws(read, /exact release build/);
    }
    writeJSON(receipt, manifest);
    for (const name of [manifest.filename, manifest.filename + '.sha256']) {
        const file = path.join(temp, name);
        const original = fs.readFileSync(file);
        const changed = Buffer.from(original);
        changed[0]! ^= 1;
        fs.writeFileSync(file, changed);
        assert.throws(read, /exact release build/);
        fs.writeFileSync(file, original);
    }
    fs.unlinkSync(path.join(temp, manifest.filename + '.sha256'));
    assert.throws(read, /ENOENT/);
});

test('rejects invalid tag, source commit and canonical artifact fields', t => {
    const {temp, manifest} = pack(t);
    const zip = assetIdentity(manifest.filename, fs.readFileSync(path.join(temp, manifest.filename)));
    const sum = assetIdentity(zip.name + '.sha256', fs.readFileSync(path.join(temp, zip.name + '.sha256')));
    for (const invalidTag of [tag + '\n', 'v0.0.0', 'v0.0.0-beta.0100', tag + '/extra']) {
        assert.throws(() => sdkDescriptor(invalidTag, commit, checkoutCompatibility, zip, sum), /prerelease tag/);
    }
    assert.throws(() => sdkDescriptor(tag, commit.toUpperCase(), checkoutCompatibility, zip, sum), /source commit/);
    assert.throws(() => sdkDescriptor(tag, commit, checkoutCompatibility, zip, {...sum, name: zip.name}), /asset identity/);
    for (const invalid of [{name: '/foreign.zip'}, {bytes: 0}, {bytes: 1.5}, {sha256: zip.sha256.toUpperCase()}, {sha256: 'abc'}]) {
        assert.throws(() => sdkDescriptor(tag, commit, checkoutCompatibility, {...zip, ...invalid}, sum), /asset identity/);
    }
});

test('requires explicit exact engine builds and all seven protocol versions', () => {
    const {engines, protocols} = checkoutCompatibility;
    for (const invalid of [
        null, {...checkoutCompatibility, url: 'https://example.test'},
        {engines: [], protocols}, {engines: ['4.7'], protocols},
        {engines: [engines[0], engines[0]], protocols}, {engines: [engines[0] + '\n'], protocols},
        {engines, protocols: {worker: 1}}, {engines, protocols: {...protocols, unknown: 1}},
        ...[-1, 1.5, '1', Number.MAX_SAFE_INTEGER + 1].map(worker => ({engines, protocols: {...protocols, worker}})),
    ]) assert.throws(() => sdkCompatibility(invalid), /Invalid SDK/);
    assert.equal(sdkCompatibility({engines, protocols: {...protocols, live: 0, worker: 2}}).protocols.worker, 2);
});
