/** LAYOUT-02D graphical acceptance against an immutable direct-Yarn install. */
import fs from 'node:fs';
import path from 'node:path';
import {ROOT, ERROR, gitDirty, gitHead, newSandbox, parseCLI, runCommand, sha256, writeJSON} from './compat-kit.ts';
import {buttonImportsPackage} from './button-imports-package.ts';

const baseline = process.argv.includes('--baseline');
const options = parseCLI(process.argv.slice(2).filter(arg => arg !== '--baseline'));
if (process.platform !== 'linux') throw Error('Approved Linux engines only');
const packed = buttonImportsPackage(path.join(options.output, 'packed'), 'clip-escape');
const addon = 'node_modules/@papercraftgames/estragon/addons/estragon';

for (const selection of options.engines) {
 const box = newSandbox(selection);
 const out = path.join(options.output, selection.label);
 fs.mkdirSync(out, {recursive: true});
 const results: Record<string, unknown> = {};
 try {
  async function run(name: string, args: string[], marker?: string, env = box.env) {
   const log = path.join(out, name + '.log');
   const expected = name === 'scene' && !baseline;
   const result = await runCommand(args, box.project, env, log, marker,
    {timeout: 60000, abortOnError: !expected, expectedErrors: expected});
   const output = fs.readFileSync(log, 'utf8');
   if (expected) {
    const before = output.indexOf('CLIP_ESCAPE_EXPECTED_BEGIN');
    const after = output.indexOf('CLIP_ESCAPE_EXPECTED_END');
    const diagnostics = output.split(/\r?\n/).filter(line => ERROR.test(line));
    const singular = /^ERROR: app\/Home\.gogo:\d+:\d+: singular containing transform; previous native placement retained$/;
    if (before < 0 || after <= before || diagnostics.length !== 1 || !singular.test(diagnostics[0] ?? '')
     || !output.slice(before, after).includes(diagnostics[0] ?? '')) {
     result.status = 'FAIL';
     result.reason = 'Unexpected singular-transform diagnostics: ' + JSON.stringify(diagnostics);
    }
   }
   results[name] = result;
   writeJSON(path.join(out, 'results.json'), results);
   process.stdout.write(output);
   if (result.status !== 'PASS') throw Error(name + ': ' + result.reason);
  }
  const fixture = 'app';
  fs.mkdirSync(path.join(box.project, fixture), {recursive: true});
  writeJSON(path.join(box.project, 'package.json'), {name: 'clip-escape-consumer', private: true, packageManager: 'yarn@1.22.22'});
  await run('install', ['corepack', 'yarn@1.22.22', 'add', '--offline', '--exact', '--ignore-scripts', '--non-interactive',
   '--cache-folder', path.join(box.workspace, 'yarn-cache'), 'file:' + packed.tarball], undefined, process.env);
  for (const file of ['Home.gogo', 'build.gd', 'scene.gd', 'matrix.gd']) {
   fs.writeFileSync(path.join(box.project, fixture, file),
    fs.readFileSync(path.join(ROOT, 'tests/clip_escape', file === 'Home.gogo' ? 'app/Home.gogo' : file), 'utf8').replaceAll('res://addons/estragon', 'res://' + addon));
  }
  writeJSON(path.join(box.project, 'gogo.config.json'), {version: 1, source_roots: [fixture]});
  fs.writeFileSync(path.join(box.project, 'project.godot'), `config_version=5
[display]
window/size/viewport_width=640
window/size/viewport_height=480
[rendering]
renderer/rendering_method="gl_compatibility"
`);
  const args = [box.binary, '--path', box.project, '--audio-driver', 'Dummy'];
  const graphics = ['--rendering-method', 'gl_compatibility', '--rendering-driver', 'opengl3'];
  await run('build', [...args, '--headless', '--script', 'res://' + fixture + '/build.gd'], 'CLIP_ESCAPE_BUILD_OK');
  await run('matrix', [...args, ...graphics, '--script', 'res://' + fixture + '/matrix.gd'], 'CLIP_ESCAPE_MATRIX_OK');
  await run('scene', [...args, ...graphics, '--script', 'res://' + fixture + '/scene.gd', '--', ...(baseline ? ['--baseline'] : [])], 'CLIP_ESCAPE_SCENE_OK');
  for (const file of fs.readdirSync(box.project).filter(name => name.endsWith('.png'))) {
   fs.copyFileSync(path.join(box.project, file), path.join(out, file));
  }
  if (gitDirty() || gitHead() !== packed.manifest.sourceHead) throw Error('Source changed during acceptance');
  for (const [file, hash] of Object.entries(packed.manifest.files)) {
   if (sha256(path.join(box.project, 'node_modules/@papercraftgames/estragon', file)) !== hash) throw Error('Installed bytes changed: ' + file);
  }
  writeJSON(path.join(out, 'provenance.json'), {source: packed.manifest.sourceHead, tarball: packed.manifest.tarball_sha256,
   engine: box.version, binary: box.inputHash, baseline, command: process.argv, installedBytesUnchanged: true});
 } finally {
  box.dispose();
 }
}
