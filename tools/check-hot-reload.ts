/** HOT-01 isolated native feasibility probe. Opt-in only. */
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { setTimeout as pause } from 'node:timers/promises';
import { ROOT, copyTree, parseCLI, newSandbox, indexProject, runCommand, sha256, writeJSON } from './compat-kit.ts';
import { buttonImportsPackage } from './button-imports-package.ts';

const modes = ['stock', 'retained', 'fresh', 'literal'];
const large = process.argv.includes('--large');
const review = process.argv.includes('--review');
const reviewBaseline = process.argv.includes('--review-baseline');
const revised = process.argv.includes('--revised');
const baseline = process.argv.includes('--baseline');
const portArg = process.argv.find(arg => arg.startsWith('--debug-port='));
const port = portArg ? Number(portArg.slice('--debug-port='.length)) : null;
if (port !== null && (!Number.isInteger(port) || port < 1024 || port > 65535)) throw Error('Invalid local debugger port');
const demoArg = process.argv.find(arg => arg.startsWith('--demo='));
const demo = demoArg?.slice('--demo='.length);
if (demoArg && (!demo || !path.isAbsolute(demo))) throw Error('Expected an absolute GogoDemo checkout');
const differential = process.argv.includes('--differential');
const scaling = process.argv.includes('--scaling');
const samplesArg = process.argv.find(arg => arg.startsWith('--samples='));
const fanoutArg = process.argv.find(arg => arg.startsWith('--fanout='));
const wideArg = process.argv.find(arg => arg.startsWith('--wide-method='));
const samples = samplesArg ? Number(samplesArg.split('=')[1]) : 6;
const fanout = fanoutArg ? Number(fanoutArg.split('=')[1]) : 0;
const width = wideArg ? Number(wideArg.split('=')[1]) : 0;
if (!Number.isInteger(samples) || samples < 1 || samples > 40 || !Number.isInteger(fanout) || fanout < 0 || fanout > 100 || !Number.isInteger(width) || width < 0 || width > 160) throw Error('Invalid scaling workload');
if ((samplesArg || fanoutArg || wideArg) && !scaling) throw Error('Sample, fan-out and render width options require --scaling');
const clockTicks = scaling || demo ? execFileSync('getconf', ['CLK_TCK'], {encoding: 'utf8'}).trim() : '';
const countArg = process.argv.find(arg => arg.startsWith('--unaffected='));
const unaffected = countArg ? Number(countArg.split('=')[1]) : 0;
if (!Number.isInteger(unaffected) || unaffected < 0) throw Error('Expected a nonnegative --unaffected count');
const modeIndex = process.argv.indexOf('--mode');
const mode = modeIndex === -1 ? null : process.argv[modeIndex + 1];
if (modeIndex !== -1 && ![...modes,'product'].includes(mode ?? '')) throw Error('Unknown probe mode');
if ((demo || differential || review || reviewBaseline || large || revised || baseline || scaling || unaffected) && mode!=='product') throw Error('--large requires --mode product');
const options = parseCLI(process.argv.slice(2).filter((arg, index) => !['--large','--revised','--baseline','--scaling','--review','--review-baseline','--differential',countArg,samplesArg,fanoutArg,wideArg,demoArg,portArg].includes(arg) && (modeIndex === -1 || ![modeIndex, modeIndex + 1].includes(index + 2))));
if (process.platform !== 'linux') throw Error('Use the approved Linux engines');
const addon = 'node_modules/@papercraftgames/estragon/addons/estragon';
const driver = 'tests/hot_reload';
const packed = buttonImportsPackage(path.join(options.output, 'packed'), 'hot01');
const failed: string[] = [];

async function drivePlay(project: string, signal: AbortSignal): Promise<void> {
    for (const [action, key] of [['main', 'F5'], ['current', 'F6']] as const) {
        const marker = path.join(project, '.godot', 'hot01-play-' + action);
        while (!fs.existsSync(marker)) {
            await pause(50);
            if (signal.aborted) return;
        }
        const id = execFileSync('xdotool', ['search', '--onlyvisible', '--name', 'HOT-01 native feasibility'],
            { encoding: 'utf8', timeout: 5000 }).trim().split('\n')[0]!;
        execFileSync('xdotool', ['windowactivate', '--sync', id, 'key', key], { timeout: 5000 });
    }
}

for (const engine of options.engines) {
    for (const selection of mode ? [mode] : modes) {
        const box = newSandbox(engine);
        const out = path.join(options.output, engine.label, selection);
        fs.mkdirSync(out, { recursive: true });
        const args = [box.binary, '--path', box.project, '--audio-driver', 'Dummy'];
        const stage = async (label: string, command: string[], marker?: string, env = box.env) => {
            const log = path.join(out, label + '.log');
            const data = await runCommand(command, label === 'install' ? box.project : box.workspace, env, log, marker,
                { timeout: revised || scaling || demo ? 300000 : 150000, abortOnError: label !== 'editor' });
            process.stdout.write(fs.readFileSync(log, 'utf8'));
            writeJSON(path.join(out, label + '.json'), data);
            return data;
        };
        try {
            fs.mkdirSync(box.project, { recursive: true });
            writeJSON(path.join(box.project, 'package.json'), { name: 'hot01-consumer', private: true, packageManager: 'yarn@1.22.22' });
            const installed = await stage('install', ['corepack', 'yarn@1.22.22', 'add', '--offline', '--exact', '--ignore-scripts',
                '--non-interactive', '--cache-folder', path.join(box.workspace, 'yarn-cache'), 'file:' + packed.tarball], undefined, process.env);
            if (installed.status !== 'PASS') throw Error('Direct Yarn install failed');
            for (const file of fs.readdirSync(path.join(ROOT, driver))) {
                const directory = path.join(box.project, file.endsWith('.gogo') ? 'app' : driver);
                fs.mkdirSync(directory, { recursive: true });
                let code = fs.readFileSync(path.join(ROOT, driver, file), 'utf8').replaceAll('res://addons/estragon', 'res://' + addon);
                if (selection==='product' && file==='Leaf.gogo') {
                    code = code.replace('width={160.0}', 'width={160.0} background_color="#112233"');
                    if (width > 0) {
                        code = code.replace('static func caption()', 'const Column = preload("res://' + addon + '/runtime/node/vbox.gd")\n\nstatic func caption()');
                        code = code.replace(/\treturn (<Text .*\/>)/, (_, text) => [
                            '\treturn <Column>', '\t\t' + text,
                            ...Array.from({length: width}, (_, index) => '\t\t<Text key="' + index + '" text="Representative row ' + index + '" />'),
                            '\t</Column>',
                        ].join('\n'));
                    }
                    if (large) {
                        const entry = `const Column = preload("res://${addon}/runtime/node/vbox.gd")\n`;
                        code = code.replace('static func caption()', entry + '\nstatic func caption()');
                        code = code.replace(/\treturn (<Text .*\/>)/, (_, text) => [
                            '\tvar rows: Array = []',
                            '\tfor index in range(120):',
                            '\t\trows.append(<Text name={"Row" + str(index)} text={"Row " + str(index)} />)',
                            '\treturn <Column>', '\t\t' + text, '\t\t{rows}', '\t</Column>',
                        ].join('\n'));
                    }
                }
                if (selection==='product' && file==='Host.gogo') {
                    const column = `const Column = preload("res://${addon}/runtime/node/vbox.gd")\n`;
                    code = code.replace('const Leaf =', column + 'const Leaf =');
                    const rows = ['\t\t<Column name="Rows">',
                        '\t\t\t<Text key="a" name="A" text="Alpha" />',
                        '\t\t\t<Text key="b" name="B" text="Beta" />',
                        '\t\t</Column>'].join('\n');
                    code = code.replace('\t\t<Leaf key="leaf" name="Leaf" />', '\t\t<Leaf key="leaf" name="Leaf" />\n' + rows);
                    code = code.replace('\t\t{self.helper()}', '\t\t{self.helper()}\n\t\t<Text name="HotCaption" text="Host caption one" />');
                }
                if ((revised || baseline || scaling) && file==='Host.gogo') {
                    code = code.replace('func build_view() -> Element:', [
                        'layout const <Recipe gap="4px">', '\t<Main />', '</Recipe>', '',
                        'func build_view() -> Element:', '\tvar style := {"background_color": "#112233"}',
                    ].join('\n'));
                    code = code.replace('</Entry>', [
                        '\t<Recipe name="Recipe" width="100%">',
                        '\t\t\t<Main><Text name="BodyText" {...style}>Body one</Text></Main>',
                        '\t\t</Recipe>', '\t</Entry>',
                    ].join('\n'));
                }
                if ((revised || baseline) && file==='Base.gogo') {
                    code = code.replace('@bindable var page', '@bindable var alternative: String = "Typxzed"\n@bindable var page');
                }
                fs.writeFileSync(path.join(directory, file), code);
            }
            if (review || reviewBaseline) {
                const leaf = fs.readFileSync(path.join(box.project, 'app', 'Leaf.gogo'), 'utf8');
                fs.writeFileSync(path.join(box.project, 'app', 'Lazy.gogo'), leaf.replace('Leaf one', 'Lazy one'));
            }
            if (review) fs.writeFileSync(path.join(box.project, driver, 'stock.txt'), 'Stock original\n');
            for (let i = 0; i < fanout; i++) {
                fs.writeFileSync(path.join(box.project, 'app', 'Fan' + i + '.gogo'),
                    'extends Node2D\nconst Element = preload("res://' + addon + '/runtime/composition/element.gd")\nconst Leaf = preload("Leaf.gd")\nfunc build_view() -> Element:\n\treturn <Leaf />\n');
            }
            for (let i = 0; i < unaffected; i++) {
                fs.writeFileSync(path.join(box.project, 'app', 'Unrelated'+i+'.gogo'),
                    'extends RefCounted\nstatic func label() -> String: return "Unrelated one"\n');
            }
            if (demo) {
                fs.rmSync(path.join(box.project,"app"), {recursive:true});
                copyTree(path.join(demo,"app"), path.join(box.project,"app"));
            }
            writeJSON(path.join(box.project, 'gogo.config.json'), { version: 1, source_roots: ['app'] });
            fs.writeFileSync(path.join(box.project, 'project.godot'), `config_version=5
[application]
config/name="HOT-01 native feasibility"
config/features=PackedStringArray("4.0", "GL Compatibility")
run/main_scene="res://${driver}/game.tscn"
[display]
window/size/viewport_width=${demo ? 960 : 640}
window/size/viewport_height=${demo ? 720 : 360}
[rendering]
renderer/rendering_method="gl_compatibility"
`);
            fs.writeFileSync(path.join(box.project, driver, 'game.tscn'), `[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://${driver}/${demo ? "demo" : "game"}.gd" id="1"]

[node name="Game" type="Node"]
script = ExtResource("1")
`);
            if (differential) {
                for (const file of fs.readdirSync(path.join(box.project, "app"))) fs.unlinkSync(path.join(box.project, "app", file));
                const proof = await stage("differential", [...args, "--headless", "--script", "res://" + driver + "/incremental.gd"], "HOT01_INCREMENTAL_OK");
                if (proof.status !== "PASS") throw Error("Warm/cold differential failed");
                writeJSON(path.join(out, "provenance.json"), {source: packed.manifest.sourceHead, engine: box.version, binary_sha256: box.inputHash, command: process.argv, package: packed.manifest.tarball_sha256});
                for (const [file, hash] of Object.entries(packed.manifest.files)) {
                    if (sha256(path.join(box.project, "node_modules/@papercraftgames/estragon", file)) !== hash) throw Error("Installed byte changed: " + file);
                }
                continue;
            }
            const indexed = await indexProject(box, box.project, path.join(out, 'import.log'), ['--audio-driver', 'Dummy']);
            writeJSON(path.join(out, 'import.json'), indexed);
            if (indexed.status !== 'PASS') throw Error('Cold editor import failed');
            const metadata = path.join(box.project, '.godot/editor');
            fs.mkdirSync(metadata, { recursive: true });
            fs.writeFileSync(path.join(metadata, 'project_metadata.cfg'), '[game_view]\nembed_on_play=false\nmake_floating_on_play=false\n');
            const project = path.join(box.project, 'project.godot');
            const plainSettings = fs.readFileSync(project);
            fs.appendFileSync(project, `\n[editor_plugins]
enabled=PackedStringArray("res://${addon}/editor/plugin.cfg", "res://${driver}/plugin.cfg")
[editor]
run/main_run_args="--audio-driver Dummy --rendering-method gl_compatibility --rendering-driver opengl3"
`);
            const stopKeys = new AbortController();
            const playKeys = selection==='product' && engine.label==='4.0.4' ? drivePlay(box.project,stopKeys.signal) : Promise.resolve();
            void playKeys.catch(() => {});
            let editorPassed = false;
            try {
                const debugServer = port === null ? [] : ['--debug-server', 'tcp://127.0.0.1:' + port];
                const editor = await stage('editor', [...args, ...debugServer, '--rendering-method', 'gl_compatibility', '--rendering-driver', 'opengl3', '--editor'],
                    'HOT01_EDITOR_OK', { ...box.env, HOT01_MODE: selection, HOT01_REVISED: revised ? '1' : '0', HOT01_BASELINE: baseline ? '1' : '0', HOT01_SCALING: scaling ? '1' : '0', HOT01_REVIEW: review ? '1' : '0', HOT01_REVIEW_BASELINE: reviewBaseline ? '1' : '0', HOT01_UNAFFECTED: String(unaffected), HOT01_SAMPLES: String(samples), HOT01_CLK_TCK: clockTicks, HOT01_DEMO: demo ? "1" : "0" });
                editorPassed = editor.status==='PASS';
                if (!editorPassed) failed.push(engine.label + '/' + selection);
            } finally { stopKeys.abort(); }
            await playKeys;
            if (selection==='product' && editorPassed && !large && !baseline && !scaling && !review && !reviewBaseline && !demo) {
                fs.writeFileSync(project, Buffer.concat([plainSettings,Buffer.from('\n[editor]\nexport/convert_text_resources_to_binary=false\n')]));
                const resources = ['res://' + driver + '/game.tscn', ...['Base','Leaf','Host'].map(name => 'res://app/generated/' + name + '.gd'),
                    ...Object.keys(packed.manifest.files).filter(file=>file.startsWith('addons/estragon/runtime/') && /\.(?:gd|tres)$/.test(file))
                        .map(file=>'res://node_modules/@papercraftgames/estragon/'+file)];
                fs.writeFileSync(path.join(box.project,'export_presets.cfg'), `[preset.0]
name="HOT-01 release pack"
platform="Linux/X11"
runnable=true
export_filter="resources"
export_files=PackedStringArray(${resources.map(name=>JSON.stringify(name)).join(',')})
include_filter=""
exclude_filter=""
export_path=""
script_export_mode=1
[preset.0.options]
binary_format/architecture="x86_64"
`);
                const pack = path.join(out,'game.pck');
                const exported = await stage('export',[...args,'--headless','--editor','--export-pack','HOT-01 release pack',pack]);
                if (exported.status!=='PASS' || !fs.existsSync(pack)) throw Error('HOT-01 release pack export failed');
                const bare = path.join(box.workspace,'bare');
                fs.mkdirSync(bare);
                const packedGame = await stage('pack-runtime',[box.binary,'--path',bare,'--main-pack',pack,'--audio-driver','Dummy','--rendering-method','gl_compatibility'],
                    'HOT01_PACK_OK',{...box.env,HOT01_PACK_PROOF:'1'});
                if (packedGame.status!=='PASS') throw Error('HOT-01 packaged game failed');
            }
            writeJSON(path.join(out, 'provenance.json'), { source: packed.manifest.sourceHead, dirty: packed.manifest.sourceDirty, engine: box.version, binary_sha256: box.inputHash,
                command: process.argv, package: packed.manifest.tarball_sha256,
                demo: demo ? execFileSync("git", ["-C", demo, "rev-parse", "HEAD"], {encoding:"utf8"}).trim() : undefined });
            for (const [file, hash] of Object.entries(packed.manifest.files)) {
                if (sha256(path.join(box.project, 'node_modules/@papercraftgames/estragon', file)) !== hash) throw Error('Installed byte changed: ' + file);
            }
        } finally {
            const evidence = path.join(box.project, '.godot');
            if (fs.existsSync(evidence)) {
                for (const file of fs.readdirSync(evidence).filter(name => /^hot01-.*\.(?:png|json)$/.test(name))) {
                    fs.copyFileSync(path.join(evidence, file), path.join(out, file === 'hot01-editor.json' ? 'observations.json' : file));
                }
            }
            box.dispose();
        }
    }
}
if (failed.length) throw Error('Native probe recorded failed editor stages: ' + failed.join(', '));
