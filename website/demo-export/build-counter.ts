import assert from 'node:assert/strict';
import { execFileSync, spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { cpSync, createReadStream, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const sourceRevision = 'ab6b1c337441af80aa402b6023c35155dcaee7c1';
const engineHash = 'f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75';
const templateHash = '9714459dc071907c0f3d5f17d608faf69e7cda21331fc5d39c4503ffa4e99eec';
const recipe = fileURLToPath(new URL('./', import.meta.url));
const repository = fileURLToPath(new URL('../../', import.meta.url));
const [engineArg, templatesArg, outputArg] = process.argv.slice(2);
assert(engineArg && templatesArg && outputArg, 'Provide the Linux Godot binary, the official template archive and a new output directory.');
assert.equal(process.platform, 'linux');
assert.equal(process.arch, 'x64');
const engine = resolve(engineArg);
const templates = resolve(templatesArg);
const output = resolve(outputArg);

async function hashFile(path: string) {
  const hash = createHash('sha256');
  for await (const chunk of createReadStream(path)) hash.update(chunk);
  return hash.digest('hex');
}

assert.equal(await hashFile(engine), engineHash, 'Unexpected Godot binary');
assert.equal(await hashFile(templates), templateHash, 'Unexpected Godot export templates');

const scratch = mkdtempSync(join(tmpdir(), 'estragon-counter-web-'));
try {
  const author = join(scratch, 'author');
  const runtime = join(scratch, 'runtime');
  const templateDir = join(scratch, 'data/godot/export_templates/4.7.stable');
  const env = {
    ...process.env,
    XDG_DATA_HOME: join(scratch, 'data'),
    XDG_CONFIG_HOME: join(scratch, 'config'),
    XDG_CACHE_HOME: join(scratch, 'cache'),
  };
  mkdirSync(author);
  mkdirSync(templateDir, { recursive: true });

  const archive = execFileSync('git', [
    'archive', sourceRevision, 'addons/estragon', 'examples/counter', 'project.godot',
  ], { cwd: repository, maxBuffer: 16 * 1024 ** 2 });
  execFileSync('tar', ['-xf', '-'], { cwd: author, input: archive });
  const templateName = 'web_nothreads_release.zip';
  const template = execFileSync('unzip', ['-p', templates, `templates/${templateName}`], { maxBuffer: 16 * 1024 ** 2 });
  writeFileSync(join(templateDir, templateName), template);

  writeFileSync(join(author, 'gogo.config.json'), '{"version":1,"source_roots":["examples/counter"]}\n');
  for (const file of ['compile.gd', 'compile.gd.uid']) cpSync(join(recipe, file), join(author, file));
  const run = (path: string, ...args: string[]) => {
    const result = spawnSync(engine, ['--headless', '--path', path, ...args], { env, encoding: 'utf8', timeout: 120_000 });
    if (result.error) throw result.error;
    const log = result.stdout + result.stderr;
    assert(result.status === 0 && !/SCRIPT ERROR|Parse Error|ERROR:/.test(log), log);
    return log;
  };
  assert(run(author, '--script', 'res://compile.gd').split('\n').includes('COUNTER_BUILD_OK'));
  console.log('COUNTER_BUILD_OK');

  cpSync(join(author, 'addons/estragon/runtime'), join(runtime, 'addons/estragon/runtime'), { recursive: true });
  const sceneFiles = ['examples/counter/Counter.tscn',
    'examples/counter/generated/Counter.gd', 'examples/counter/generated/Counter.gd.uid'];
  for (const file of sceneFiles) cpSync(join(author, file), join(runtime, file));
  const project = readFileSync(join(author, 'project.godot'), 'utf8');
  const desktopViewport = 'window/size/viewport_width=960\nwindow/size/viewport_height=540';
  assert(project.includes(desktopViewport), 'Unexpected Counter project viewport');
  // Keep the scene readable on phones while the viewport still expands on wide stages.
  writeFileSync(join(runtime, 'project.godot'), project.replace(desktopViewport, [
    'window/size/viewport_width=500',
    'window/size/viewport_height=280',
    'window/stretch/mode="canvas_items"',
    'window/stretch/aspect="expand"',
  ].join('\n')));
  for (const file of ['export_presets.cfg', 'counter-shell.html']) cpSync(join(recipe, file), join(runtime, file));

  run(runtime, '--editor', '--import');
  mkdirSync(output);
  console.log(run(runtime, '--export-release', 'Counter Web', join(output, 'index.html')));
  const shell = join(output, 'index.html');
  writeFileSync(shell, readFileSync(shell, 'utf8').trimEnd() + '\n');
} finally {
  rmSync(scratch, { recursive: true, force: true });
}
