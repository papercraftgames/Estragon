/** Opt-in native proof of the SDK Live View contract with file mailboxes. */
import assert from 'node:assert/strict';
import { execFileSync, spawn, type ChildProcess } from 'node:child_process';
import { createHash, randomBytes } from 'node:crypto';
import * as fs from 'node:fs';
import * as path from 'node:path';
import { setTimeout as pause } from 'node:timers/promises';
import { copyTree, newSandbox, parseCLI, readJSON, ROOT, runCommand, sha256, writeJSON } from './compat-kit.ts';
import { packAddon } from './pack-addon.ts';
import { extractAddonZip, type ZipManifest } from './pack-addon-zip.ts';

interface Reply {
    [name: string]: unknown;
    status?: string;
    result?: { rejected: number; renders?: number; reason?: string };
}
interface Counter {
    pid: number; counter: number; title_id: number; button: number; text: string; count: number;
}
interface SourceSite {
    status: string; generation: number;
    site: { path: string; revision: string; range: { start: { offset: number }; end: { offset: number } } };
    occurrence: { instance_id: number; host_instance_id: number };
}

const argv = process.argv.slice(2);
const zipOption = argv.find(arg => arg.startsWith('--zip-only='));
const zipDir = zipOption?.slice('--zip-only='.length);
if (zipOption) assert(zipDir && path.isAbsolute(zipDir), 'Use an absolute verified ZIP build directory');
const args = parseCLI(argv.filter(arg => arg!==zipOption));
assert.equal(process.platform, 'linux');
assert(process.env.DISPLAY, 'The proof requires an Xvfb display and a window manager');
fs.mkdirSync(args.output);
const zip = zipDir ? readJSON<ZipManifest>(path.join(zipDir,'zip-manifest.json')) : null;
const npm = zip ? null : packAddon(path.join(args.output, 'pack'), true).manifest;
const payload = zip ?? npm!;
const hasSourceQueries = Object.hasOwn(payload.files,'addons/estragon/runtime/composition/source_provenance.gd');
for (const stem of ['development/live_workspace', 'runtime/composition/live_protocol', 'runtime/composition/live_session']) {
    for (const suffix of ['.gd', '.gd.uid']) {
        assert(payload.files['addons/estragon/' + stem + suffix]);
    }
}

for (const engine of args.engines) {
    const box = newSandbox(engine);
    const out = path.join(args.output, engine.label);
    const mailbox = path.join(box.workspace, 'mailbox');
    fs.mkdirSync(out);
    fs.mkdirSync(mailbox, { mode: 0o700 });
    let token = randomBytes(32).toString('hex');
    const launch = token + ':' + box.project;
    const env = { ...box.env, HOT02_MAILBOX: mailbox, ESTRAGON_STANDALONE_LIVE_VIEW: launch };
    const children: ChildProcess[] = [];
    const observations: Record<string, unknown> = {};
    const checks: string[] = [];
    const proof = (message: string) => { checks.push(message); console.log(engine.label + ' PASS ' + message); };
    const file = (name: string) => path.join(mailbox, name);
    const remove = (name: string) => fs.rmSync(file(name), { force: true });
    function child(script: string, label: string, headless: boolean, optIn: boolean) {
        const fd = fs.openSync(path.join(out, label + '.log'), 'w', 0o600);
        const process = spawn(box.binary, ['--path', box.project, '--audio-driver', 'Dummy',
            ...(headless ? ['--headless'] : []), '--script', 'res://fixture/' + script],
        { env: optIn ? env : { ...env, ESTRAGON_STANDALONE_LIVE_VIEW: token + ':' + box.workspace }, stdio: ['ignore', fd, fd] });
        fs.closeSync(fd);
        children.push(process);
        return process;
    }
    async function until<T>(label: string, find: () => T | undefined, ms = 20000): Promise<T> {
        const expires = performance.now() + ms;
        while (performance.now() < expires) {
            const value = find();
            if (value !== undefined) return value;
            await pause(30);
        }
        throw Error('Timed out: ' + label + ' (' + out + ')');
    }
    async function waitJSON<T>(name: string): Promise<T> {
        return until(name, () => fs.existsSync(file(name)) ? readJSON<T>(file(name)) : undefined);
    }
    function commandFile(name: string, text: string) {
        fs.writeFileSync(file(name + '.tmp'), text, { mode: 0o600 });
        fs.renameSync(file(name + '.tmp'), file(name));
    }
    async function request<T = Reply>(peer: 'game' | 'worker', command: string): Promise<T> {
        const reply = peer + '-reply.json';
        remove(reply);
        commandFile(peer + '-command', command);
        return waitJSON<T>(reply);
    }
    const game = <T = Reply>(command: string) => request<T>('game', command);
    const worker = (command: string) => request('worker', command);
    const xdo = (...command: string[]) => execFileSync('xdotool', command, { encoding: 'utf8', timeout: 6000 }).trim();
    const screen = (window: string, name: string) => execFileSync('import', ['-window', window, path.join(out, name + '.png')], { timeout: 6000 });
    const source = path.join(box.project, 'app/Counter.gogo');
    const artifact = () => path.join(box.project, '.godot/estragon/live', createHash('sha256').update(token).digest('hex'));
    function cleanRevision() {
        assert.deepEqual(fs.readdirSync(artifact()), []);
    }
    async function apply(expectRejected = false) {
        remove('ack.json');
        remove('shown.json');
        assert.equal((await game('apply')).queued, true);
        const ack = await waitJSON<Reply>('ack.json');
        assert.equal(ack.result?.rejected, expectRejected ? 1 : 0);
        assert.deepEqual(await worker('bad-ack'), { stale: false, wrong_token: false, in_flight: true });
        const receipt = await worker('ack');
        assert.equal(receipt.accepted, true);
        assert.equal((await worker('ack')).accepted, false);
        cleanRevision();
        if (!expectRejected) {
            const draw = await waitJSON<Reply>('shown.json');
            assert.equal(draw.revision, ack.revision);
        } else {
            await pause(80);
            assert(!fs.existsSync(file('shown.json')));
        }
        return receipt;
    }
    try {
        if (zip) {
            fs.mkdirSync(box.project);
            extractAddonZip(zipDir!, zip, box.project);
        } else {
            copyTree(path.join(args.output, 'pack/unpacked/package/addons'), path.join(box.project, 'addons'));
        }
        copyTree(path.join(ROOT, 'tests/hot_standalone'), path.join(box.project, 'fixture'));
        fs.mkdirSync(path.dirname(source));
        const original = fs.readFileSync(path.join(ROOT, 'examples/counter/Counter.gogo'), 'utf8')
            .replaceAll('../../../addons/', '../../addons/')
            .replace('Estragon native Gogo Counter', 'HOT-02 Counter before');
        fs.writeFileSync(source, original);
        fs.writeFileSync(path.join(box.project, 'project.godot'), [
            'config_version=5', '[application]', 'config/name="HOT-02 Standalone Counter"',
            '[rendering]', 'renderer/rendering_method="gl_compatibility"', ''].join('\n'));
        writeJSON(path.join(box.project, 'gogo.config.json'), { version: 1, source_roots: ['app'] });
        const index = await runCommand([box.binary, '--headless', '--editor', '--quit', '--path', box.project],
            box.workspace, box.env, path.join(out, 'import.log'));
        assert.equal(index.status, 'PASS');
        const buildWorker = child('worker.gd', 'worker', true, true);
        const ready = await waitJSON<Reply>('worker-ready.json');
        assert.equal(ready.pid, buildWorker.pid);
        assert.equal((ready.capabilities as Reply).protocol, 1);
        const ordinary = child('game.gd', 'ordinary', true, false);
        const inactive = await waitJSON<Reply>('game-ready.json');
        assert.equal(inactive.connected, false);
        assert.equal(inactive.debugger, false);
        await game('observe');
        commandFile('game-command', 'quit');
        await until('ordinary game quit', () => ordinary.exitCode === 0 ? true : undefined);
        remove('game-ready.json');
        const runtime = child('game.gd', 'game', false, true);
        const connected = await waitJSON<Reply>('game-ready.json');
        assert.equal(connected.connected, true);
        assert.equal(connected.wrong, false);
        assert.equal(connected.duplicate, false);
        assert.equal(connected.debugger, false);
        const window = await until('visible game window', () => {
            try { return xdo('search', '--all', '--onlyvisible', '--pid', String(runtime.pid), '--name', '.+').split('\n')[0]; }
            catch { return undefined; }
        });
        xdo('windowactivate', '--sync', window);
        for (const y of [160, 170, 180, 150, 190, 200]) {
            xdo('mousemove', '--window', window, '100', String(y), 'click', '1');
            await pause(125);
            if ((await game<Counter>('observe')).count === 1) break;
        }
        const before = await game<Counter>('observe');
        const beforeSite = hasSourceQueries ? await game<SourceSite>('source') : null;
        assert.equal(before.count, 1);
        assert.equal(before.pid, runtime.pid);
        assert.notEqual(before.pid, ready.pid);
        screen(window, 'before');
        observations.before = before;
        proof('opt-in game and separate target worker with native Counter input and no EngineDebugger');

        const edit = (title: string) => original.replace('HOT-02 Counter before', title);
        fs.writeFileSync(source, edit('HOT-02 Counter after'));
        assert.equal((await worker('build')).planned, true);
        await worker('invalid-packets');
        assert.deepEqual((await game('invalid')).queued, [false, false, false, false]);
        assert(!fs.existsSync(file('ack.json')));
        observations.apply = await apply();
        const after = await game<Counter>('observe');
        assert.deepEqual(after, { ...before, text: 'HOT-02 Counter after' });
        if (beforeSite) {
            const afterSite = await game<SourceSite>('source');
            for (const [site, text] of [[beforeSite,original],[afterSite,edit('HOT-02 Counter after')]] as const) {
                assert.equal(site.status,'ok');
                assert.equal(site.site.path,'res://app/Counter.gogo');
                assert.equal(site.site.revision,createHash('sha256').update(text).digest('hex'));
                assert.equal(Array.from(text).slice(site.site.range.start.offset,site.site.range.end.offset).join(''),
                    '<Button name="Increment" text="+" grow={1} pressed={increment} />');
            }
            assert.deepEqual(afterSite.occurrence,beforeSite.occurrence);
            assert(afterSite.generation>beforeSite.generation);
            observations.sources = { before: beforeSite, after: afterSite };
            proof('accepted Live View publishes the exact new authored source while retaining the mounted occurrence');
        }
        screen(window, 'after');
        observations.after = after;
        assert.equal((await game('apply')).queued, false);
        assert.equal((await worker('stale-report')).accepted, false);
        assert.equal((await worker('mismatched-report')).accepted, false);
        proof('retained native IDs, count and first draw; wrong token, module, family, stale revision, ack and build refused');

        const invalid = edit('Invalid syntax').replace('</Entry>', '</VBox>');
        fs.writeFileSync(source, invalid);
        assert.equal((await worker('build')).ok, false);
        assert.deepEqual(await game<Counter>('observe'), after);
        fs.writeFileSync(source, edit('Incompatible').replace('count += 1', 'count += 2'));
        const barrier = await worker('build');
        assert.equal(barrier.planned, false);
        assert.match(barrier.status ?? '', /restart required/i);
        assert.deepEqual(await game<Counter>('observe'), after);
        fs.writeFileSync(source, edit('Changed during offer'));
        assert.equal((await worker('unoffered-build')).ok, true);
        fs.writeFileSync(source, edit('Newer disk edit'));
        assert.equal((await worker('offer')).accepted, false);
        fs.writeFileSync(source, original);
        assert.equal((await worker('build')).planned, true);
        await apply();
        assert.deepEqual(await game<Counter>('observe'), before);
        proof('invalid and incompatible edits hold the prior view, stale disk report refused, repair and revert preserve count');

        for (const damage of ['missing', 'tamper']) {
            fs.writeFileSync(source, edit('Damaged artifact ' + damage));
            assert.equal((await worker('build')).planned, true);
            assert.equal((await worker(damage)).changed, true);
            const rejection = await apply(true);
            assert.match(rejection.result?.reason ?? '', /missing or changed local revision artifact/i);
            assert.deepEqual(await game<Counter>('observe'), before);
        }
        fs.writeFileSync(source, edit('Failed preflight').replace('width="90vw"', 'width={str("invalid length")}'));
        assert.equal((await worker('build')).planned, true);
        observations.preflight = await apply(true);
        assert.deepEqual(await game<Counter>('observe'), before);
        if (beforeSite) {
            const retained = await game<SourceSite>('source');
            assert.deepEqual(retained.site,beforeSite.site);
            assert.deepEqual(retained.occurrence,beforeSite.occurrence);
            observations.rejectedSources = retained;
        }
        fs.writeFileSync(source, edit('Repaired view'));
        assert.equal((await worker('build')).planned, true);
        await apply();
        assert.deepEqual(await game<Counter>('observe'), { ...before, text: 'Repaired view' });
        proof('missing and corrupted fragments and native preflight reject without mutation; repair applies');

        fs.writeFileSync(source, edit('Sent first'));
        assert.equal((await worker('build')).planned, true);
        for (const title of ['Queued intermediate', 'Queued latest']) {
            fs.writeFileSync(source, edit(title));
            assert.equal((await worker('build')).planned, false);
        }
        await apply();
        assert.equal((await game<Counter>('observe')).text, 'Sent first');
        assert.equal((await worker('next')).planned, true);
        await apply();
        assert.deepEqual(await game<Counter>('observe'), { ...before, text: 'Queued latest' });
        proof('one in-flight revision and latest validated queued edit coalesce');

        assert.deepEqual(await game('stop'), { wrong: false, stopped: true, again: false, reconnected: false });
        assert.equal((await game('apply')).queued, false);
        assert.equal((await worker('stop')).closed, true);
        assert(!fs.existsSync(artifact()));
        commandFile('game-command', 'quit');
        await until('game quit', () => runtime.exitCode === 0 ? true : undefined);
        await until('worker quit', () => buildWorker.exitCode === 0 ? true : undefined);
        proof('authenticated stop, no reattach, owned artifact cleanup');

        token = randomBytes(32).toString('hex');
        env.ESTRAGON_STANDALONE_LIVE_VIEW = token + ':' + box.project;
        remove('worker-ready.json');
        remove('game-ready.json');
        fs.writeFileSync(source, original);
        const faultWorker = child('worker.gd', 'fault-worker', true, true);
        await waitJSON('worker-ready.json');
        const faultGame = child('game.gd', 'fault-game', false, true);
        assert.equal((await waitJSON<Reply>('game-ready.json')).connected, true);
        assert.equal((await game('arm-commit-fault')).armed, true);
        fs.writeFileSync(source, edit('Commit failure').replace('pressed={increment}', 'pressed={reset_count}'));
        assert.equal((await worker('build')).planned, true);
        const fault = await apply(true);
        assert.equal(fault.outcome, 'retired');
        assert.equal((fault.result as Reply).post_commit, true);
        assert.match(fault.result?.reason ?? '', /native signal handler could not connect/i);
        observations.post_commit = fault;
        if (hasSourceQueries) assert.equal((await game<SourceSite>('source')).status,'retired');
        assert.equal((await game('apply')).queued, false);
        assert.equal((await worker('build')).accepted, false);
        assert.deepEqual(await game('stop'), { wrong: false, stopped: false, again: false, reconnected: false });
        assert.equal((await worker('stop')).closed, true);
        assert(!fs.existsSync(artifact()));
        commandFile('game-command', 'quit');
        await until('fault game quit', () => faultGame.exitCode === 0 ? true : undefined);
        await until('fault worker quit', () => faultWorker.exitCode === 0 ? true : undefined);
        proof('real native post-commit error retires both endpoints and emits no successful first draw');
    } finally {
        for (const process of children) if (process.exitCode === null) process.kill();
        for (const process of children) {
            await until('fixture process exit', () => process.exitCode !== null || process.signalCode !== null ? true : undefined, 5000);
        }
        writeJSON(path.join(out, 'results.json'), { engine: box.version, executable_sha256: box.inputHash,
            package: zip?.sha256 ?? npm!.tarball_sha256, source: payload.sourceHead, checks, observations });
        for (const [name, hash] of Object.entries(payload.files)) {
            if (name.startsWith('addons/')) assert.equal(sha256(path.join(box.project,name)),hash,name);
        }
        box.dispose();
    }
}
