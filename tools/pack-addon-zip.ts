/** Standalone Godot installation from the exact curated npm addon payload. */
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { crc32 } from 'node:zlib';
import { sha256, writeJSON } from './compat-kit.ts';
import { pluginVersion, tagVersion } from './package-version.ts';

const ADDON = 'addons/estragon/';
export type ZipManifest = {
    tag: string;
    sourceHead: string;
    version: string;
    filename: string;
    sha256: string;
    bytes: number;
    files: Record<string, string>;
};

// ZIP32 with stored entries, fixed DOS time (1980-01-01), and no platform
// metadata. The small addon needs neither ZIP64 nor compressor-dependent bytes.
function storedZip(entries: Map<string, Buffer>): Buffer {
    const locals: Buffer[] = [];
    const directory: Buffer[] = [];
    let offset = 0;
    for (const member of [...entries.keys()].sort()) {
        const name = Buffer.from(member, 'ascii');
        const content = entries.get(member)!;
        const local = Buffer.alloc(30);
        local.writeUInt32LE(0x04034b50);
        local.writeUInt16LE(20, 4);
        local.writeUInt16LE(33, 12);
        local.writeUInt32LE(crc32(content), 14);
        local.writeUInt32LE(content.length, 18);
        local.writeUInt32LE(content.length, 22);
        local.writeUInt16LE(name.length, 26);
        locals.push(local, name, content);

        const central = Buffer.alloc(46);
        central.writeUInt32LE(0x02014b50);
        central.writeUInt16LE(20, 4);
        local.copy(central, 6, 4, 28);
        central.writeUInt32LE(offset, 42);
        directory.push(central, name);
        offset += local.length + name.length + content.length;
    }
    const index = Buffer.concat(directory);
    const end = Buffer.alloc(22);
    end.writeUInt32LE(0x06054b50);
    end.writeUInt16LE(entries.size, 8);
    end.writeUInt16LE(entries.size, 10);
    end.writeUInt32LE(index.length, 12);
    end.writeUInt32LE(offset, 16);
    return Buffer.concat([...locals, index, end]);
}

export function extractAddonZip(directory: string, manifest: ZipManifest, project: string): void {
    const archive = path.join(directory, manifest.filename);
    if (manifest.filename !== `estragon-${tagVersion(manifest.tag)}.zip` || sha256(archive) !== manifest.sha256) {
        throw Error('Standalone ZIP identity mismatch');
    }
    const members = execFileSync('unzip', ['-Z1', archive], {encoding: 'utf8'}).trimEnd().split('\n');
    if (JSON.stringify(members) !== JSON.stringify(Object.keys(manifest.files).sort()) ||
        members.some(file => !/^addons\/estragon\/(?:[a-z0-9_\/-]+[a-z0-9_.-]*|LICENSE|README\.md)$/.test(file) ||
            file.split('/').some(part => !part || part.startsWith('.')))) {
        throw Error('ZIP member list differs from safe addon allowlist');
    }
    if (fs.readdirSync(project).length) throw Error('ZIP verification requires an empty destination');
    execFileSync('unzip', ['-q', archive, '-d', project]);
    for (const file of members) {
        const installed = path.join(project, file);
        if (!fs.lstatSync(installed).isFile() || sha256(installed) !== manifest.files[file]) {
            throw Error('Extracted ZIP member differs from staged bytes: ' + file);
        }
    }
}

export function packAddonZip(packed: string, output: string, tag: string, head: string, readme: string): ZipManifest {
    const version = tagVersion(tag);
    const npm = JSON.parse(fs.readFileSync(path.join(packed, 'package-manifest.json'), 'utf8'));
    if (npm.sourceHead !== head || npm.sourceDirty !== false || npm.overlay.tag !== tag || npm.version !== version) {
        throw Error('ZIP requires the clean exact-tag npm pack');
    }
    const unpacked = path.join(packed, 'unpacked/package');
    const entries = new Map<string, Buffer>();
    const files: Record<string, string> = {};
    for (const [file, hash] of Object.entries(npm.files)) {
        if (!file.startsWith(ADDON) && file !== 'LICENSE') continue;
        const input = path.join(unpacked, file);
        if (sha256(input) !== hash) throw Error('ZIP input differs from packed npm payload: ' + file);
        const member = file === 'LICENSE' ? ADDON + file : file;
        files[member] = sha256(input);
        entries.set(member, fs.readFileSync(input));
    }
    if (!entries.has(ADDON + 'LICENSE') || pluginVersion(entries.get(ADDON + 'editor/plugin.cfg')!.toString()) !== version) {
        throw Error('ZIP license or version mismatch');
    }
    entries.set(ADDON + 'README.md', fs.readFileSync(readme));
    files[ADDON + 'README.md'] = sha256(readme);
    const filename = `estragon-${version}.zip`;
    const archive = path.join(output, filename);
    const zip = storedZip(entries);
    fs.writeFileSync(archive, zip, {flag: 'wx'});
    const manifest = {tag, sourceHead: head, version, filename, sha256: sha256(archive), bytes: zip.length, files};
    fs.writeFileSync(archive + '.sha256', `${manifest.sha256}  ${filename}\n`, {flag: 'wx'});
    writeJSON(path.join(output, 'zip-manifest.json'), manifest);
    return manifest;
}
