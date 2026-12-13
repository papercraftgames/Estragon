/** Wire format for the SDK release readiness asset. */
import { createHash } from 'node:crypto';
import { tagVersion } from './package-version.ts';
import { REPOSITORY } from './release-context.ts';

export const SDK_DESCRIPTOR = 'estragon-sdk.json';
const PROTOCOLS = [
    'worker', 'language', 'live', 'source_queries', 'application_rename',
    'source_provenance', 'semantic_diagnostics',
] as const;
type Compatibility = {engines: string[]; protocols: Record<typeof PROTOCOLS[number], number>};
type AssetIdentity = {name: string; bytes: number; sha256: string};

function fields(value: unknown, keys: readonly string[], label: string): Record<string, unknown> {
    if (!value || typeof value !== 'object' || Array.isArray(value) ||
        Object.keys(value).length !== keys.length || keys.some(key => !Object.hasOwn(value, key))) {
        throw Error('Invalid SDK ' + label + ' fields');
    }
    return value as Record<string, unknown>;
}

export function sdkCompatibility(value: unknown): Compatibility {
    const {engines, protocols} = fields(value, ['engines', 'protocols'], 'compatibility');
    if (!Array.isArray(engines) || engines.length === 0 || new Set(engines).size !== engines.length ||
        engines.some(engine => typeof engine !== 'string' || engine.trim() !== engine ||
            !/^\d+\.\d+(?:\.\d+)?\.[a-z0-9]+\.official\.[0-9a-f]{9}$/.test(engine))) {
        throw Error('Invalid SDK Godot build identities');
    }
    const record = fields(protocols, PROTOCOLS, 'protocol');
    const canonical = {} as Compatibility['protocols'];
    for (const protocol of PROTOCOLS) {
        const version = record[protocol];
        if (typeof version !== 'number' || !Number.isSafeInteger(version) || version < 0) {
            throw Error('Invalid SDK protocol version: ' + protocol);
        }
        canonical[protocol] = version;
    }
    return {engines: [...engines].sort(), protocols: canonical};
}

export function assetIdentity(name: string, content: Uint8Array): AssetIdentity {
    if (content.byteLength === 0) throw Error('Empty release asset: ' + name);
    return {name, bytes: content.byteLength, sha256: createHash('sha256').update(content).digest('hex')};
}

export function sdkDescriptor(tag: string, commit: string, compatibility: unknown,
    archive: AssetIdentity, checksum: AssetIdentity): Buffer {
    const version = tagVersion(tag);
    const filename = 'estragon-' + version + '.zip';
    if (commit.length !== 40 || !/^[0-9a-f]{40}$/.test(commit)) {
        throw Error('Invalid SDK source commit');
    }
    for (const [asset, expected] of [[archive, filename], [checksum, filename + '.sha256']] as const) {
        if (asset.name !== expected || !Number.isSafeInteger(asset.bytes) || asset.bytes <= 0 ||
            asset.sha256.length !== 64 || !/^[0-9a-f]{64}$/.test(asset.sha256)) {
            throw Error('Invalid SDK asset identity: ' + expected);
        }
    }
    const assetFields = ({name, bytes, sha256}: AssetIdentity) => ({name, bytes, sha256});
    return Buffer.from(JSON.stringify({
        schema: 1, repository: REPOSITORY, tag, commit, version,
        archive: assetFields(archive), checksum: assetFields(checksum),
        compatibility: sdkCompatibility(compatibility),
    }, null, 2) + '\n');
}
