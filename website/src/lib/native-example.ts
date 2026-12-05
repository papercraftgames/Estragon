import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { basename, dirname, resolve } from 'node:path';
import { examplesRevision, readRepositoryFile, sourceURL } from './documentation-source.ts';

export interface NativeExample {
  source: string;
  sourceSha256: string;
  scene: string;
  sceneSha256: string;
  proof: { report: string; revision: string; engines: string[]; qualification: string };
  capture?: { path: string; sha256: string; engine: string; alt: string; caption: string };
}

function verifyDigest(data: string | Buffer, sha256: string, path: string) {
  if (createHash('sha256').update(data).digest('hex') !== sha256) {
    throw new Error(`Native example changed: ${path}. Review the tutorial and refresh its digest.`);
  }
}

export function inspectExample(example: NativeExample) {
  const { source, scene, sourceSha256, sceneSha256, proof, capture } = example;
  if (!source.startsWith('examples/') || !source.endsWith('.gogo') || scene !== source.replace(/\.gogo$/, '.tscn')) {
    throw new Error(`Expected a paired Gogo source and scene: ${source} / ${scene}`);
  }
  const code = readRepositoryFile(source);
  const sceneText = readRepositoryFile(scene);
  readRepositoryFile(proof.report);
  verifyDigest(code, sourceSha256, source);
  verifyDigest(sceneText, sceneSha256, scene);
  if (capture && !proof.engines.includes(capture.engine)) {
    throw new Error(`Capture engine is outside the reviewed example coverage: ${source}`);
  }
  const folder = dirname(source);
  const generated = `${folder}/generated/${basename(source, '.gogo')}.gd`;
  readRepositoryFile(generated);
  const lines = sceneText.split(/\r?\n/);
  const resource = lines.find(line => line.startsWith('[ext_resource type="Script" ') &&
    line.includes(` path="res://${generated}" `));
  const id = resource?.match(/ id="([^"]+)"\]$/)?.[1];
  const rootStart = lines.findIndex(line => line.startsWith('[node '));
  const nextNode = lines.findIndex((line, index) => index > rootStart && line.startsWith('[node '));
  const root = lines[rootStart]?.match(/^\[node name="([^"]+)" type="([^"]+)"/);
  if (!id || !root || !lines.slice(rootStart + 1, nextNode < 0 ? undefined : nextNode).includes(`script = ExtResource("${id}")`)) {
    throw new Error(`Scene root must attach the generated example script: ${scene}`);
  }
  const config = JSON.parse(readRepositoryFile('gogo.config.json')) as { source_roots: string[] };
  return { code, folder, generated, rootName: root[1], rootType: root[2], configured: config.source_roots.includes(folder) };
}

export function capturePath(slug: string) {
  return `/examples/captures/${slug}.png`;
}

export function readCapture(capture: NonNullable<NativeExample['capture']>) {
  if (!/^(?:docs\/evidence|tests\/[a-z0-9_]+\/[a-z0-9_]+)\/[A-Za-z0-9_/.-]+\.png$/.test(capture.path) ||
      capture.path.split('/').some(part => part.startsWith('.'))) {
    throw new Error(`Unexpected native capture path: ${capture.path}`);
  }
  const png = readFileSync(resolve(process.cwd(), '..', capture.path));
  verifyDigest(png, capture.sha256, capture.path);
  if (png.subarray(0, 8).toString('hex') !== '89504e470d0a1a0a' || png.toString('ascii', 12, 16) !== 'IHDR') {
    throw new Error(`Invalid PNG capture: ${capture.path}`);
  }
  return { png, width: png.readUInt32BE(16), height: png.readUInt32BE(20) };
}

export function exampleManifest(example: NativeExample, slug: string) {
  const { code, configured, ...sceneInfo } = inspectExample(example);
  return {
    source: example.source,
    sourceSha256: example.sourceSha256,
    sourceURL: sourceURL(example.source, undefined, examplesRevision),
    scene: example.scene,
    sceneSha256: example.sceneSha256,
    sceneURL: sourceURL(example.scene, undefined, examplesRevision),
    ...sceneInfo,
    proof: example.proof,
    ...(example.capture ? { capture: { ...example.capture, url: capturePath(slug) } } : {}),
  };
}
