/** Focused installed-SDK queries and native composition on the approved Linux engines. */
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { copyFile, copyTree, ERROR, gitDirty, gitHead, newSandbox, parseCLI, ROOT, runCommand, sha256, writeJSON } from './compat-kit.ts';
import { packAddon } from './pack-addon.ts';

const args = parseCLI(process.argv.slice(2));
assert.equal(process.platform, 'linux');
assert(process.env.DISPLAY, 'Use Xvfb for the native graphics and reactivity probes');
const packed = packAddon(path.join(args.output, 'pack'), true);
const fixtures = path.join(ROOT, 'tests/sdk_dogfood');
const addon = 'node_modules/@papercraftgames/estragon/addons/estragon';

for (const engine of args.engines) {
    const box = newSandbox(engine);
    const out = path.join(args.output, engine.label);
    const results: Record<string, unknown> = {};
    try {
        function project(name: string): string {
            const project = path.join(box.workspace, name);
            fs.mkdirSync(project);
            fs.writeFileSync(path.join(project, 'project.godot'), [
                'config_version=5', '[application]', 'config/name="SDK-DOGFOOD-01"',
                '[rendering]', 'renderer/rendering_method="gl_compatibility"', '',
            ].join('\n'));
            return project;
        }

        async function godot(name: string, projectPath: string, script: string, marker: RegExp, options: {
            headless?: boolean; expectedError?: RegExp; extra?: string[];
        } = {}) {
            const logFile = path.join(out, name+'.log');
            const result = await runCommand([box.binary, '--path', projectPath, '--audio-driver', 'Dummy',
                ...(options.headless ? ['--headless'] : []), '--script', script, ...(options.extra ?? [])],
            box.workspace, box.env, logFile, undefined, {
                abortOnError: !options.expectedError, expectedErrors: !!options.expectedError,
            });
            const log = fs.readFileSync(logFile, 'utf8');
            const errors = log.split(/\r?\n/).filter(line => ERROR.test(line));
            if (!marker.test(log) || errors.length !== Number(!!options.expectedError) ||
                errors.some(line => !options.expectedError?.test(line))) result.status = 'FAIL';
            results[name] = result;
            writeJSON(path.join(out, 'results.json'), results);
            if (result.status !== 'PASS') throw Error(name+' failed\n'+log);
            console.log(engine.label+' '+name+' PASS');
        }

        const worker = project('worker');
        writeJSON(path.join(worker, 'package.json'), { name: 'source-query-worker', private: true, packageManager: 'yarn@1.22.22' });
        const install = await runCommand(['corepack', 'yarn@1.22.22', 'add', '--offline', '--exact', '--ignore-scripts',
            '--non-interactive', '--cache-folder', path.join(box.workspace, 'yarn-cache'), 'file:'+packed.tarball],
        worker, { ...box.env, PATH: process.env.PATH, COREPACK_ENABLE_PROJECT_SPEC: '0' }, path.join(out, 'install.log'));
        assert.equal(install.status, 'PASS', 'direct Yarn install');
        copyFile(path.join(fixtures, 'source_queries.gd'), path.join(worker, 'probe.gd'));
        copyFile(path.join(ROOT, 'examples/counter/Counter.gogo'), path.join(worker, 'Counter.gogo'));
        await godot('references', worker, 'res://probe.gd', /^SDK292_SOURCE_QUERIES checked=\d+ failed=0$/m,
            { headless: true, extra: ['--', 'res://'+addon] });
        copyTree(path.join(fixtures, 'application'), path.join(worker, 'application'));
        for (const phase of ['prepare', 'original', 'renamed']) {
            await godot('application-'+phase, worker, 'res://application/worker.gd',
                new RegExp('^SDK298_APPLICATION '+phase+' checked=\\d+ failed=0$', 'm'),
                { headless: true, extra: ['--', 'res://'+addon, phase, packed.manifest.tarball_sha256] });
        }
        for (const [file, hash] of Object.entries(packed.manifest.files)) {
            assert.equal(sha256(path.join(worker, 'node_modules/@papercraftgames/estragon', file)), hash, file);
        }

        const native = project('native');
        copyTree(path.join(args.output, 'pack/unpacked/package/addons'), path.join(native, 'addons'));
        copyTree(path.join(fixtures, 'fixtures'), path.join(native, 'fixtures'));
        copyTree(path.join(fixtures, 'reactivity'), path.join(native, 'reactivity'));
        copyTree(path.join(fixtures, 'provenance'), path.join(native, 'provenance'));
        copyTree(path.join(ROOT, 'examples/counter'), path.join(native, 'examples/counter'));
        copyFile(path.join(fixtures, 'rotations.gd'), path.join(native, 'rotations.gd'));
        await godot('rotations', native, 'res://rotations.gd', /^SDK292_ROTATIONS checked=\d+ failed=0$/m, {
            expectedError: /^ERROR: res:\/\/fixtures\/Rotations\.gogo:\d+:\d+ \(spread key 'rotation_degrees'\): attribute 'rotation_degrees': incompatible native value type; previous tree retained$/,
        });
        copyFile(path.join(native, 'cube.png'), path.join(out, 'cube.png'));
        await godot('reactivity-build', native, 'res://reactivity/build.gd', /^SDK292_REACTIVITY_BUILD_OK$/m, { headless: true });
        await godot('foreign-context', native, 'res://reactivity/context.gd', /^SDK292_CONTEXT rejected=true repaired=true$/m, {
            expectedError: /^ERROR: Invalid composition output or foreign boundary conflict; previous tree retained$/,
        });
        await godot('retained-leaves', native, 'res://reactivity/retained_leaves.gd', /^SDK294_RETAINED_LEAVES checked=\d+ failed=0$/m, {
            expectedError: /^ERROR: res:\/\/reactivity\/LeafContext\.gogo:\d+:\d+: attribute 'text': incompatible native value type; previous tree retained$/,
        });
        await godot('reactivity', native, 'res://reactivity/fixture_probe.gd', /^LIFECYCLE child retained and updated=true$/m);
        await godot('provenance', native, 'res://provenance/probe.gd', /^SDK298_PROVENANCE checked=\d+ failed=0$/m, {
            expectedError: /^ERROR: res:\/\/provenance\/Host\.gogo:\d+:\d+ \(spread key 'text'\): attribute 'text': incompatible native value type; previous tree retained$/,
        });
        await godot('reactivity-provenance', native, 'res://reactivity/fixture_probe.gd', /^SDK298_PROVENANCE_COST child queries=240/m,
            { extra: ['--', 'provenance'] });
        assert.equal(gitHead(), packed.manifest.sourceHead);
        assert(!gitDirty());
        writeJSON(path.join(out, 'provenance.json'), {
            engine: box.version, binary_sha256: box.inputHash, source_commit: packed.manifest.sourceHead,
            tarball_sha256: packed.manifest.tarball_sha256, canonical_uids: packed.manifest.canonical_uids,
            immutable_installed_bytes: true, cube_sha256: sha256(path.join(out, 'cube.png')),
        });
    } finally {
        box.dispose();
    }
}
