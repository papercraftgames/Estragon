import assert from 'node:assert/strict';
import { test } from 'node:test';
import { missingAttachments, publishAttachments } from '../../tools/release-addon-zip.ts';
import { SDK_DESCRIPTOR } from '../../tools/sdk-release-descriptor.ts';

const archive = {name: 'estragon-0.1.0-beta.61.zip', size: 100, digest: 'sha256:archive', type: 'application/zip'};
const checksum = {name: archive.name + '.sha256', size: 90, digest: 'sha256:checksum', type: 'text/plain'};
const files = [archive, checksum];
const uploaded = files.map(asset => ({...asset, state: 'uploaded'}));

test('ZIP attachment can start, resume or rerun', () => {
    assert.deepEqual(missingAttachments([], files), files);
    assert.deepEqual(missingAttachments([uploaded[0]!], files), [checksum]);
    assert.deepEqual(missingAttachments(uploaded, files), []);
});

test('ZIP attachment rejects mismatches before choosing any missing asset', () => {
    const good = uploaded[1]!;
    for (const conflict of [
        {...good, digest: 'sha256:different'},
        {...good, digest: null},
        {...good, size: 1},
        {...good, state: 'starter'},
    ]) {
        assert.throws(() => missingAttachments([conflict], files), /mismatched or incomplete/);
    }
    assert.throws(() => missingAttachments([good, good], files), /mismatched or incomplete/);
});

function publication(initial: ReturnType<typeof uploadedAsset>[] = []) {
    const assets = [...initial];
    const events: string[] = [];
    const list = () => {
        events.push('list');
        return [...assets];
    };
    const upload = async (file: typeof archive) => {
        events.push(file.name);
        assets.push(uploadedAsset(file));
    };
    return {assets, events, list, upload};
}

function uploadedAsset(asset: typeof archive) {
    return {...asset, state: 'uploaded'};
}

const descriptor = {name: SDK_DESCRIPTOR, size: 880, digest: 'sha256:descriptor', type: 'application/json'};

test('publishes the SDK descriptor only after GitHub verifies the two payload assets', async () => {
    const {events, list, upload} = publication();
    await publishAttachments(files, descriptor, list, upload);
    assert.deepEqual(events, ['list', archive.name, checksum.name, 'list', descriptor.name, 'list']);
});

test('resumes exact partial uploads and reruns complete publications without a write', async () => {
    for (const initial of [[archive], [checksum], files, [...files, descriptor]]) {
        const {events, list, upload} = publication(initial.map(uploadedAsset));
        await publishAttachments(files, descriptor, list, upload);
        assert.deepEqual(events.filter(event => event !== 'list'),
            [...files, descriptor].filter(file => !initial.includes(file)).map(file => file.name));
    }
    const legacy = publication();
    await publishAttachments(files, undefined, legacy.list, legacy.upload);
    assert.deepEqual(legacy.events, ['list', archive.name, checksum.name, 'list']);
});

test('an interrupted upload leaves the descriptor absent and a retry finishes the same release', async () => {
    for (const failed of [...files, descriptor]) {
        const {assets, list, upload} = publication();
        await assert.rejects(publishAttachments(files, descriptor, list, async file => {
            if (file === failed) throw Error('interrupted');
            await upload(file);
        }), /interrupted/);
        assert(!assets.some(asset => asset.name === descriptor.name));
        const retry = publication(assets);
        await publishAttachments(files, descriptor, retry.list, retry.upload);
        assert.deepEqual(retry.assets.map(asset => asset.name), [...files, descriptor].map(asset => asset.name));
    }
});

test('refuses asset conflicts and an existing descriptor without its complete payload', async () => {
    for (const initial of [
        [{...uploadedAsset(archive), digest: 'sha256:different'}],
        [{...uploadedAsset(checksum), state: 'starter'}],
        [{...uploadedAsset(descriptor), digest: 'sha256:different'}],
        [uploadedAsset(descriptor), uploadedAsset(archive)],
        [uploadedAsset(descriptor), uploadedAsset(descriptor)],
    ]) {
        const {events, list, upload} = publication(initial);
        await assert.rejects(publishAttachments(files, descriptor, list, upload), /mismatched|incomplete|complete verified/);
        assert.deepEqual(events, ['list']);
    }
    const legacy = publication([uploadedAsset(descriptor)]);
    await assert.rejects(publishAttachments(files, undefined, legacy.list, legacy.upload), /complete verified/);
    assert.deepEqual(legacy.events, ['list']);
});

test('fails when GitHub cannot confirm an upload and never marks unverified payloads ready', async () => {
    for (const omitted of [...files, descriptor]) {
        const {events, list, upload} = publication();
        await assert.rejects(publishAttachments(files, descriptor, list, async file => {
            if (file !== omitted) await upload(file);
        }), /missing after upload/);
        assert(!events.includes(descriptor.name));
    }
});
