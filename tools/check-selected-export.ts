/** Native Linux selected-scene proof with authenticated matching debug templates. */
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { copyFile, copyTree, gitHead, indexProject, newSandbox, parseCLI, ROOT, runCommand, sha256, writeJSON } from './compat-kit.ts';

const args = parseCLI(process.argv.slice(2));
assert.equal(process.platform, 'linux');
assert(process.env.DISPLAY, 'Use Xvfb for the actual exported game');
const templateRoot = process.env.ESTRAGON_EXPORT_TEMPLATES ?? '';
assert(path.isAbsolute(templateRoot), 'Point ESTRAGON_EXPORT_TEMPLATES to the extracted official templates');
const templateHashes = {
    '4.0.4': 'a0342a73eb533b5919af52cbc26defbd003fa6d5a1df5793a972e2fb6df66156',
    '4.7': 'edaf3670eefe230dc711319e7bd4d08e546652a1c93922910d07baaf2d775fa0',
};

// Directory headers of the two stock, unencrypted PCK formats under test.
// See core/io/file_access_pack.cpp in the pinned Godot tags.
function members(file: string): string[] {
    const pack = fs.readFileSync(file);
    assert.equal(pack.toString('ascii', 0, 4), 'GDPC');
    const version = pack.readUInt32LE(4);
    assert([2, 3, 4].includes(version) && !(pack.readUInt32LE(20) & 1));
    let offset = version === 2 ? 96 : Number(pack.readBigUInt64LE(32));
    const count = pack.readUInt32LE(offset);
    assert(count > 0 && count < 10000);
    offset += 4;
    const files: string[] = [];
    for (let index=0; index<count; index++) {
        const length = pack.readUInt32LE(offset);
        offset += 4;
        assert(length > 0 && offset + length + 36 <= pack.length);
        files.push(pack.toString('utf8', offset, offset + length).replace(/\0+$/, '').replace(/^res:\/\//, ''));
        offset += length + 36;
    }
    assert.equal(files.length, new Set(files).size);
    return files.sort();
}

const fixtures = path.join(ROOT, 'tests/sdk_export');
const logo = 'Assets/Estragon Centered Logo.png';
for (const engine of args.engines) {
    const template = path.join(templateRoot, engine.label, 'linux_debug.x86_64');
    assert.equal(sha256(template), templateHashes[engine.label], 'native template digest');
    const box = newSandbox(engine);
    const out = path.join(args.output, engine.label);
    const evidence: Record<string, unknown> = { source: gitHead(), version: box.version, engine: box.inputHash, template: sha256(template) };
    try {
        copyTree(path.join(ROOT, 'addons'), path.join(box.project, 'addons'));
        for (const name of ['Host.gogo', 'Badge.gogo']) copyFile(path.join(fixtures, name), path.join(box.project, 'app', name));
        for (const name of [logo, logo+'.import']) copyFile(path.join(ROOT, name), path.join(box.project, name));
        // A real unrelated scene reveals accidental all-resource fallback.
        fs.writeFileSync(path.join(box.project, 'unselected.tscn'), '[gd_scene format=3]\n[node name="Unselected" type="Node"]\n');
        const settings = [
            'config_version=5', '[application]', 'config/name="Estragon selected-scene proof"',
            '[display]', 'window/size/viewport_width=420', 'window/size/viewport_height=250',
            '[rendering]', 'renderer/rendering_method="gl_compatibility"', '',
        ].join('\n');
        const project = path.join(box.project, 'project.godot');
        fs.writeFileSync(project, settings);
        writeJSON(path.join(box.project, 'gogo.config.json'), { version: 1, source_roots: ['app'] });
        assert.equal((await indexProject(box, box.project, path.join(out, 'import-assets.log'))).status, 'PASS');
        copyFile(path.join(ROOT, 'tests/lists/build.gd'), path.join(box.project, 'build.gd'));
        assert.equal((await runCommand([box.binary, '--headless', '--path', box.project, '--script', 'res://build.gd'],
            box.project, box.env, path.join(out, 'build.log'), 'LISTS_BUILD_OK')).status, 'PASS');
        fs.rmSync(path.join(box.project, 'build.gd'));
        copyFile(path.join(fixtures, 'main.tscn.txt'), path.join(box.project, 'app/main.tscn'));
        const launch = settings.replace('[display]', 'run/main_scene="res://app/main.tscn"\n[display]');
        fs.writeFileSync(project, launch);
        assert.equal((await indexProject(box, box.project, path.join(out, 'import-generated.log'))).status, 'PASS');

        const modes = engine.label==='4.7' ? ['all', 'scene-only', 'scene-text', 'explicit'] : ['all', 'scene-text', 'explicit'];
        for (const mode of modes) {
            const target = path.join(out, mode);
            fs.mkdirSync(target, { recursive: true });
            fs.writeFileSync(project, launch + (mode!=='scene-only' ? '\n[editor]\nexport/convert_text_resources_to_binary=false\n' : ''));
            const runtime = path.join(box.project, 'addons/estragon/runtime');
            const explicit = fs.readdirSync(runtime, { recursive: true, encoding: 'utf8' })
                .filter(file => /\.(gd|tres)$/.test(file)).sort().map(file => 'res://addons/estragon/runtime/'+file);
            const files = ['res://app/main.tscn', ...mode === 'explicit' ? [
                'res://app/generated/Host.gd', 'res://app/generated/Badge.gd', 'res://'+logo, ...explicit,
            ] : []];
            const preset = [
                '[preset.0]', 'name="SDK294 native"', 'platform="Linux/X11"', 'runnable=true',
                'export_filter="'+(mode==='all' ? 'all_resources' : mode==='explicit' ? 'resources' : 'scenes')+'"',
                'export_files=PackedStringArray('+files.map(file => JSON.stringify(file)).join(', ')+')',
                'include_filter=""', 'exclude_filter=""', 'export_path=""', 'script_export_mode=1',
                '[preset.0.options]', 'binary_format/architecture="x86_64"', 'binary_format/embed_pck=false',
                'custom_template/debug='+JSON.stringify(template), '',
            ].join('\n');
            fs.writeFileSync(path.join(box.project, 'export_presets.cfg'), preset);
            fs.writeFileSync(path.join(target, 'export_presets.cfg'), preset);
            const executable = path.join(target, 'demo.x86_64');
            const exporting = await runCommand([box.binary, '--headless', '--editor', '--path', box.project,
                '--export-debug', 'SDK294 native', executable], box.project, box.env, path.join(target, 'export.log'));
            assert.equal(exporting.status, 'PASS', mode+' export');
            const pack = path.join(target, 'demo.pck');
            const contents = members(pack);
            const runtimeResult = await runCommand([executable, '--audio-driver', 'Dummy'], target, box.env, path.join(target, 'launch.log'),
                'SDK294_EXPORTED_RUN_OK', { timeout: 10000, abortOnError: true });
            evidence[mode] = { exporting, runtime: runtimeResult, pack: sha256(pack), executable: sha256(executable), members: contents };
            writeJSON(path.join(out, 'results.json'), evidence);
            console.log(engine.label+' '+mode+' artifact '+runtimeResult.status+' members='+contents.length);
            if (mode==='scene-only' || mode==='scene-text') continue;
            assert.equal(runtimeResult.status, 'PASS', mode+' native launch. See '+path.join(target,'launch.log'));
            assert(fs.existsSync(path.join(target, 'export.png')), 'rendered native artifact');
            if (mode==='explicit') {
                for (const name of ['app/main.tscn','app/generated/Host.gd','app/generated/Badge.gd',
                    'addons/estragon/runtime/composition/element.gd','addons/estragon/runtime/composition/state.tres']) {
                    assert(contents.includes(name) || contents.includes(name+'.remap'), 'missing '+name);
                }
                assert(contents.includes(logo+'.import'), 'asset import remap');
                assert(contents.every(name => !/(unselected\.tscn|addons\/estragon\/(compiler|editor)\/|\.gogo$|\.map\.json$)/.test(name)), 'selected export includes unrelated source or dev tooling');
            }
        }
    } finally {
        box.dispose();
    }
}
