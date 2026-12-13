/** Focused live diagnostics and stock CodeEdit proof on the approved Linux engines. */
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { copyFile, copyTree, ERROR, gitDirty, gitHead, indexProject, newSandbox, parseCLI, ROOT, runCommand, writeJSON } from './compat-kit.ts';

const options = parseCLI(process.argv.slice(2), { editor: true });
assert.equal(process.platform, 'linux');
if (options.editor) assert(process.env.DISPLAY, 'Run the stock editor proof under Xvfb.');
fs.mkdirSync(options.output, { recursive: true });

for (const engine of options.engines) {
    const box = newSandbox(engine);
    const out = path.join(options.output, engine.label);
    try {
        const app = path.join(box.project, 'app');
        fs.mkdirSync(app, { recursive: true });
        copyTree(path.join(ROOT, 'addons/estragon'), path.join(box.project, 'addons/estragon'));
        copyFile(path.join(ROOT, 'tests/native_compiler/CounterMaterial.gogo'), path.join(app, 'CounterMaterial.gogo'));
        copyFile(path.join(ROOT, 'tests/native_compiler/live_diagnostics.gd'), path.join(box.project, 'probe.gd'));
        fs.writeFileSync(path.join(box.project, 'gogo.config.json'), '{"version":1,"source_roots":["app"]}\n');
        const config = 'config_version=5\n[application]\nconfig/name="LANG-DIAG acceptance"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n';
        const project = path.join(box.project, 'project.godot');
        fs.writeFileSync(project, config);
        const common = [box.binary, '--audio-driver', 'Dummy', '--path', box.project];
        const workerLog = path.join(out, 'worker.log');
        const debuggerFlags = engine.label === '4.7' ? ['--debug', '--ignore-error-breaks', '--skip-breakpoints'] : [];
        const worker = await runCommand([...common, '--headless', ...debuggerFlags, '--script', 'res://probe.gd'],
            box.workspace, box.env, workerLog, undefined, { expectedErrors: true });
        let inRejection = false;
        let buildErrors = 0;
        const workerText = fs.readFileSync(workerLog, 'utf8');
        for (const line of workerText.split(/\r?\n/)) {
            if (line === 'LANG-DIAG BEGIN expected build rejection') inRejection = true;
            if (line === 'LANG-DIAG END expected build rejection') inRejection = false;
            if (ERROR.test(line)) {
                if (inRejection && /^SCRIPT ERROR: Parse Error: Invalid argument for "_gogo_build_\d+\(\)" function: argument \d+ should be "Material" but is "int"\.$/.test(line)) {
                    buildErrors++;
                } else {
                    worker.status = 'FAIL';
                }
            }
        }
        if (buildErrors !== Number(engine.label === '4.7') || inRejection ||
            !/^LANG-DIAG native capability=(?:true|false) checks=\d+ failures=\[\]$/m.test(workerText)) worker.status = 'FAIL';
        writeJSON(path.join(out, 'worker.json'), { ...worker, buildErrors, head: gitHead(), dirty: gitDirty(), version: box.version, sha256: box.inputHash });
        console.log(engine.label, 'worker', worker.status);
        if (worker.status !== 'PASS') throw Error(workerText);

        if (options.editor) {
            const fixtures = path.join(ROOT, 'tests/editor_diagnostics');
            const harness = path.join(box.project, 'tests/editor_diagnostics');
            for (const file of ['plugin.cfg', 'driver.gd', 'driver.gd.uid']) copyFile(path.join(fixtures, file), path.join(harness, file));
            for (const file of ['LiveBaseFixture.gogo', 'Consumer.gogo']) copyFile(path.join(fixtures, file), path.join(app, file));
            for (let index = 0; index < 16; index++) {
                const directory = path.join(app, 'scripts', 'group-'+Math.floor(index/4));
                fs.mkdirSync(directory, { recursive: true });
                fs.writeFileSync(path.join(directory, 'helper-'+index+'.gd'), 'extends RefCounted\nfunc value() -> int: return '+index+'\n');
            }
            const imported = await indexProject(box, box.project, path.join(out, 'import.log'), ['--audio-driver', 'Dummy']);
            assert.equal(imported.status, 'PASS', fs.readFileSync(path.join(out, 'import.log'), 'utf8'));
            fs.writeFileSync(project, config + '[editor_plugins]\nenabled=PackedStringArray("res://addons/estragon/editor/plugin.cfg", "res://tests/editor_diagnostics/plugin.cfg")\n');
            const editorLog = path.join(out, 'editor.log');
            const editor = await runCommand([...common, '--editor', '--rendering-method', 'gl_compatibility', '--rendering-driver', 'opengl3'], box.workspace,
                { ...box.env, ESTRAGON_DIAGNOSTIC_CAPTURE: path.join(out, 'editor.png') }, editorLog,
                'LANG-DIAG EDITOR PASS', { timeout: 80000 });
            writeJSON(path.join(out, 'editor.json'), editor);
            console.log(engine.label, 'editor', editor.status);
            if (editor.status !== 'PASS') throw Error(fs.readFileSync(editorLog, 'utf8'));
        }
    } finally {
        box.dispose();
    }
}
