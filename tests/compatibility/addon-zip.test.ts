import assert from 'node:assert/strict';
import { test } from 'node:test';
import { missingAttachments } from '../../tools/release-addon-zip.ts';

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
