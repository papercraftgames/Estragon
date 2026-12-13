import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { dirname, join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';
import { parse, type DefaultTreeAdapterTypes as HTML } from 'parse5';
import { counterExcerpts, installationExamples } from '../src/lib/repository-source.ts';
import { examplesRevision, readExcerpt, readRepositoryFile, repository, revision, sourceURL, type Excerpt } from '../src/lib/documentation-source.ts';
import { exampleManifest, inspectExample, readCapture } from '../src/lib/native-example.ts';
import { checkoutRun, goDoInstructions, goDoRun, packageInstall } from '../src/lib/run-instructions.ts';

const repo = new URL('../../', import.meta.url);
const dist = new URL('../dist/', import.meta.url);
const site = 'https://estragon.papercraft.games';
const read = (path: string, from = dist) => readFileSync(new URL(path, from), 'utf8');

function elements(root: HTML.ParentNode): HTML.Element[] {
  return root.childNodes.flatMap(node => 'tagName' in node ? [node, ...elements(node)] : []);
}

function text(node: HTML.ChildNode): string {
  if ('value' in node) return node.value;
  return 'childNodes' in node ? node.childNodes.map(text).join('') : '';
}

const attr = (node: HTML.Element, name: string) => node.attrs.find(item => item.name === name)?.value;
const select = (nodes: HTML.Element[], tag: string, name: string, value: string) =>
  nodes.find(node => node.tagName === tag && attr(node, name) === value);

interface SourcePage {
  route: string;
  revision: string;
  sources: { path: string; url: string }[];
  snippets: (Excerpt & { id: string; url: string })[];
  example?: ReturnType<typeof exampleManifest>;
}

const manifestPath = 'docs/source-manifest.json';
const demoRoutes = ['/demos/', '/demos/go-do/', '/demos/counter/'];
const counterRevision = 'ab6b1c337441af80aa402b6023c35155dcaee7c1';
const goDoRevision = '640ed698ab14b1c2ca6c2f023dfc9c3407db8445';
const ideAsset = 'ide/media/estragon-ide-scene.png';
const ideOrigin = 'https://github.com/papercraftgames/estragon-ide/blob/1e22be663133f644ae6699981bddc4f725949d93/docs/evidence/ide-uxr-07/scene-dark.png';
const demoAssets = [
  'demos/media/go-do-workspace.png',
  ...['index.html', 'index.js', 'index.wasm', 'index.pck', 'index.audio.worklet.js',
    'index.audio.position.worklet.js', 'notices.txt'].map(file => `demos/play/counter/${file}`),
];
const manifest: { revision: string; pages: SourcePage[] } = JSON.parse(read(manifestPath));
assert.equal(manifest.revision, revision);
const documentation = new Map(manifest.pages.map(page => [page.route, page]));
assert.equal(documentation.size, manifest.pages.length, 'Duplicate documentation routes');
for (const [route, entry] of documentation) {
  assert(/^\/(docs|api|examples)\/(?:[a-z][a-z0-9]*(?:-[a-z0-9]+)*\/)?$/.test(route), `Invalid article route: ${route}`);
  assert.equal(entry.revision, route.startsWith('/examples/') ? examplesRevision : revision);
  assert.equal(Boolean(entry.example), route.startsWith('/examples/') && route !== '/examples/');
}
for (const index of ['/docs/', '/api/', '/examples/']) assert(documentation.has(index), `Missing index: ${index}`);

const files = readdirSync(dist, { recursive: true, withFileTypes: true });
assert(files.every(file => file.isFile() || file.isDirectory()), 'Artifact must contain regular files');
const artifactPath = (file: typeof files[number]) => relative(fileURLToPath(dist), join(file.parentPath, file.name));
const output = new Set(files.filter(file => file.isFile()).map(artifactPath));
const findAsset = (pattern: RegExp) => {
  const matches = [...output].filter(file => pattern.test(file));
  assert.equal(matches.length, 1, `Missing or duplicate output: ${pattern}`);
  return matches[0];
};
const css = new Set([...output].filter(file => /^_astro\/[\w.-]+\.css$/.test(file)));
assert(css.size > 0, 'Missing website stylesheets');
const allowed = [
  'index.html',
  'london_README.txt',
  'threshold.svg',
  manifestPath,
  ...[...documentation.keys()].map(route => route.slice(1) + 'index.html'),
  ...demoRoutes.map(route => route.slice(1) + 'index.html'),
  ...demoAssets,
  ideAsset,
  ...css,
  findAsset(/^_astro\/CopyButton\.[\w.-]+\.js$/),
  findAsset(/^_astro\/CounterStage\.[\w.-]+\.js$/),
  findAsset(/^_astro\/AnalyticsConsent\.[\w.-]+\.js$/),
  findAsset(/^_astro\/analytics\.[\w.-]+\.js$/),
];
for (const { example } of documentation.values()) {
  if (example?.capture) allowed.push(example.capture.url.slice(1));
}
for (const [pattern, path] of [
  [/^_astro\/Estragon Centered Logo\.[\w-]+\.png$/, 'Assets/Estragon%20Centered%20Logo.png'],
  [/^_astro\/Estragon Horizontal Logo Black\.[\w-]+\.svg$/, 'Assets/Estragon%20Horizontal%20Logo%20Black.svg'],
  [/^_astro\/LondonTwo\.[\w-]+\.ttf$/, 'Assets/Fonts/LondonTwo.ttf'],
] as const) {
  const file = findAsset(pattern);
  allowed.push(file);
  assert.deepEqual(readFileSync(new URL(file, dist)), readFileSync(new URL(path, repo)), file);
}
assert.deepEqual(output, new Set(allowed), 'Unexpected files in public artifact');
const demoChecksums = read('website/demo-export/SHA256SUMS', repo).trim().split('\n');
assert.equal(demoChecksums.length, demoAssets.length);
const verifiedDemoAssets = new Set<string>();
for (const line of demoChecksums) {
  const match = line.match(/^([a-f0-9]{64})  (.+)$/);
  assert(match, `Invalid demo checksum: ${line}`);
  const [, digest, asset] = match;
  assert(demoAssets.includes(asset) && !verifiedDemoAssets.has(asset), asset);
  const data = readFileSync(new URL(asset, dist));
  assert.equal(createHash('sha256').update(data).digest('hex'), digest, asset);
  verifiedDemoAssets.add(asset);
}
const idePNG = readFileSync(new URL(ideAsset, dist));
assert.deepEqual(idePNG, readFileSync(new URL('website/public/' + ideAsset, repo)));
assert.equal(createHash('sha1').update(`blob ${idePNG.length}\0`).update(idePNG).digest('hex'),
  'de78e66960ad67018cd66d56ef6bd785ea3f8f7b', 'IDE capture differs from the reviewed upstream Git blob');
assert.equal(idePNG.subarray(0, 8).toString('hex'), '89504e470d0a1a0a');
assert.equal(idePNG.readUInt32BE(16), 1440);
assert.equal(idePNG.readUInt32BE(20), 900);
const artifactBytes = [...output].reduce((bytes, file) => bytes + statSync(new URL(file, dist)).size, 0);
const directories = new Set(allowed.flatMap(file => {
  const parents = [];
  for (let dir = dirname(file); dir !== '.'; dir = dirname(dir)) parents.push(dir);
  return parents;
}));
assert.deepEqual(new Set(files.filter(file => file.isDirectory()).map(artifactPath)), directories);

const referenceBytes = readFileSync(new URL('Assets/Website/estragon-threshold.html', repo));
const referenceHash = createHash('sha1').update(`blob ${referenceBytes.length}\0`).update(referenceBytes).digest('hex');
assert.equal(referenceHash, '1dc1488314ddd1c4778ad4beb3857d264fd7c0bb', 'Approved reference was edited');
const poster = referenceBytes.toString().match(/<svg class="threshold-art"[\s\S]*?<\/svg>/)?.[0];
// Preserve the original artwork, allowing only the owner-approved seamless inversion.
assert(poster, 'Approved Threshold artwork missing');
const seamlessPoster = poster.replace(' class="threshold-art"', '')
  .replace("<clipPath id=\"upper\"><path d=\"M0 0H1440V142L0 252Z\"/></clipPath>", "")
  .replace("M0 267L1440 157V462H0Z", "M0 271L1440 161V462H0Z")
  .replace("<g clip-path=\"url(#upper)\">", "<g>")
  .replace("<path d=\"M0 271L1440 161V462H0Z\" fill=\"#111\"/>\n<g clip-path=\"url(#lower)\">", "<g clip-path=\"url(#lower)\"><rect width=\"1440\" height=\"462\" fill=\"#111\"/>\n")
  .replace("327.15989320676357", "308.15989320676357");
assert.equal(read('threshold.svg').trimEnd(), seamlessPoster);

const pages = new Map(['/', ...documentation.keys(), ...demoRoutes].map(route => {
  const nodes = elements(parse(read(route.slice(1) + 'index.html')));
  const ids = nodes.flatMap(node => attr(node, 'id') ?? []);
  assert.equal(new Set(ids).size, ids.length, `Duplicate HTML IDs on ${route}`);
  return [route, { nodes, ids }] as const;
}));
const usedCSS = new Set<string>();
let links = 0;

function checkLink(href: string, route: string) {
  assert(href && href !== '#', `Empty link on ${route}`);
  const url = new URL(href, site + route);
  assert.equal(url.protocol, 'https:', href);
  links++;
  if (url.origin === site) {
    const path = decodeURIComponent(url.pathname);
    assert(output.has(path.slice(1) + (path.endsWith('/') ? 'index.html' : '')), `Missing target ${href} on ${route}`);
    if (css.has(path.slice(1))) usedCSS.add(path.slice(1));
    if (url.hash) assert(pages.get(path)?.ids.includes(decodeURIComponent(url.hash.slice(1))), `Missing anchor ${href} on ${route}`);
  }
  const match = url.origin === 'https://github.com' &&
    url.pathname.match(/^\/papercraftgames\/Estragon\/(blob|tree)\/(main|[a-f0-9]{40})(?:\/(.+))?$/);
  if (match) {
    const [, kind, ref, path = ''] = match;
    const isCounterDemoSource = route === '/demos/counter/' &&
      ref === counterRevision && path === 'examples/counter/Counter.gogo';
    assert(ref === 'main' || ref === revision || ref === examplesRevision || isCounterDemoSource,
      `Unexpected Estragon source revision: ${href}`);
    const anchor = url.hash.slice(1);
    assert.equal(statSync(new URL(path, repo)).isDirectory(), kind === 'tree', href);
    const span = anchor.match(/^L(\d+)-L(\d+)$/);
    if (span) {
      assert(+span[1] >= 1 && +span[2] >= +span[1] && +span[2] <= read(path, repo).split('\n').length, href);
    } else if (anchor) {
      const headings = read(path, repo).matchAll(/^#{1,6}\s+(.+)$/gm);
      assert([...headings].some(([, heading]) => heading.toLowerCase().replace(/[^\w\s-]/g, '').replace(/\s+/g, '-') === anchor),
        `Missing repository anchor: ${href}`);
    }
  }
}

// A diagonal arrow promises a new tab, not simply an off-site destination.
function checkAnchorBehavior(node: HTML.Element, route: string) {
  const href = attr(node, 'href');
  if (!href) return;
  const url = new URL(href, site + route);
  const opensNewTab = attr(node, 'target') === '_blank';
  const diagonal = text(node).includes('↗');
  assert.equal(diagonal, opensNewTab, `Misleading new-tab indicator: ${href} on ${route}`);
  if (url.origin === site) {
    assert(!opensNewTab, `Internal navigation must stay in the current tab: ${href}`);
  }
  if (opensNewTab) {
    const rel = new Set((attr(node, 'rel') ?? '').split(/\s+/));
    assert(rel.has('noopener') && rel.has('noreferrer'), `Unsafe new-tab link: ${href}`);
    assert(attr(node, 'aria-label')?.endsWith(' (opens in a new tab)'), `Missing accessible new-tab notice: ${href}`);
    assert(elements(node).some(child => child.tagName === 'span' && text(child).trim() === '↗' &&
      attr(child, 'aria-hidden') === 'true'), `Missing decorative new-tab arrow: ${href}`);
  }
}

for (const [route, { nodes }] of pages) {
  for (const node of nodes) if (node.tagName === 'a') checkAnchorBehavior(node, route);
  const github = nodes.filter(node => node.tagName === 'a' &&
    attr(node, 'href') === 'https://github.com/papercraftgames/Estragon' && attr(node, 'target') === '_blank');
  assert(github.length >= 2, `Missing shared GitHub new-tab actions on ${route}`);
  const consent = nodes.filter(node => attr(node, 'data-analytics-consent') !== undefined);
  assert.equal(consent.length, 1, `Expected one analytics consent control on ${route}`);
  assert.equal(attr(consent[0], 'data-canonical-path'), route);
  assert.equal(attr(consent[0], 'data-enabled'), process.env.PUBLIC_ESTRAGON_ANALYTICS_READY === 'true' ? 'true' : 'false');
  assert.equal(attr(select(nodes, 'meta', 'name', 'referrer')!, 'content'), 'strict-origin');
  assert.deepEqual(new Set(attr(consent[0], 'data-routes')?.split(' ')), new Set(pages.keys()));
  assert(!read(route.slice(1) + 'index.html').includes('googletagmanager.com'), 'Analytics must load only after consent');
  assert.equal(attr(select(nodes, 'link', 'rel', 'canonical')!, 'href'), site + route);
  assert.equal(attr(select(nodes, 'meta', 'property', 'og:url')!, 'content'), site + route);
  assert.equal(attr(select(nodes, 'meta', 'name', 'color-scheme')!, 'content'), 'light');
  assert.equal(nodes.filter(node => node.tagName === 'h1').length, 1, `Expected one H1 on ${route}`);
  for (const node of nodes) {
    for (const name of ['href', 'src']) {
      const value = attr(node, name);
      if (value !== undefined) checkLink(value, route);
    }
  }
  checkLink(attr(select(nodes, 'meta', 'property', 'og:image')!, 'content')!, route);
}
assert.deepEqual(usedCSS, css, 'Unreferenced stylesheet');
for (const file of css) {
  for (const [, url] of read(file).matchAll(/url\(["']?([^"')]+)["']?\)/g)) checkLink(url, '/' + file);
}

let snippets = 0;
let examples = 0;
for (const [route, entry] of documentation) {
  const { nodes, ids } = pages.get(route)!;
  const anchors = new Set(nodes.filter(node => node.tagName === 'a').map(node => attr(node, 'href')));
  assert(entry.sources.length > 0, `Missing sources on ${route}`);
  for (const { path, url } of entry.sources) {
    assert.equal(url, sourceURL(path, undefined, entry.revision));
    readRepositoryFile(path);
    assert(anchors.has(url), `Missing source citation ${url} on ${route}`);
  }
  assert.equal(nodes.filter(node => node.tagName === 'pre').length, entry.snippets.length + Number(Boolean(entry.example)),
    `Untracked code block on ${route}`);
  for (const snippet of entry.snippets) {
    assert.equal(snippet.url, sourceURL(snippet.path, snippet, entry.revision));
    assert(anchors.has(snippet.url) && ids.includes(snippet.id), `Missing excerpt citation on ${route}`);
    const pre = select(nodes, 'pre', 'data-excerpt', snippet.id);
    assert(pre, `Missing rendered excerpt: ${snippet.id} on ${route}`);
    assert.equal(text(pre), readExcerpt(snippet), `Rendered excerpt drift on ${route}`);
    snippets++;
  }
  if (entry.example) {
    const { example } = entry;
    examples++;
    const slug = route.split('/')[2];
    assert.deepEqual(example, exampleManifest(example, slug), `Inconsistent native scene manifest on ${route}`);
    for (const url of [
      example.sourceURL,
      example.sceneURL,
      sourceURL(example.proof.report, undefined, examplesRevision),
      `${repository}/commit/${example.proof.revision}`,
    ]) assert(anchors.has(url), `Missing tutorial source link: ${url}`);
    const full = select(nodes, 'pre', 'data-excerpt', 'full-source');
    assert(full, `Missing full source on ${route}`);
    assert.equal(text(full), inspectExample(example).code, `Full source drift on ${route}`);
    assert(select(nodes, 'button', 'data-copy-button', 'Source'), `Missing full source copy control on ${route}`);
    const recipe = select(nodes, 'div', 'data-run-recipe', slug);
    assert(recipe, `Missing run instructions on ${route}`);
    const recipeCode = select(elements(recipe), 'code', 'data-copy-target', '');
    assert(recipeCode && text(recipeCode) === checkoutRun(example.scene, example.generated), route);
    assert(select(elements(recipe), 'button', 'data-copy-button', 'Scene commands'), route);
    if (example.capture) {
      const capture = select(nodes, 'img', 'src', example.capture.url);
      assert(capture && attr(capture, 'alt') === example.capture.alt, `Missing capture or alternative text on ${route}`);
      assert.deepEqual(readFileSync(new URL(example.capture.url.slice(1), dist)), readCapture(example.capture).png);
      assert(anchors.has(sourceURL(example.capture.path, undefined, examplesRevision)), `Missing native capture citation on ${route}`);
    }
    assert(select(pages.get('/examples/')!.nodes, 'a', 'href', route), `Tutorial missing from the examples index: ${route}`);
  }
}

const home = pages.get('/')!.nodes;
assert.equal(text(home.find(node => node.tagName === 'h1')!).replace(/\s+/g, ' ').trim(), 'Build without waiting.');
for (const route of ['/docs/', '/api/', '/examples/', '/demos/']) assert(select(home, 'a', 'href', route), `Missing homepage link: ${route}`);
const ideFeature = select(home, 'section', 'id', 'ide');
assert(ideFeature && attr(ideFeature, 'aria-labelledby') === 'ide-title');
const ideNodes = elements(ideFeature);
assert.equal(text(select(ideNodes, 'h2', 'id', 'ide-title')!), 'Estragon IDE');
for (const href of ['https://github.com/papercraftgames/estragon-ide/releases',
  'https://github.com/papercraftgames/estragon-ide', ideOrigin]) {
  assert.equal(attr(select(ideNodes, 'a', 'href', href)!, 'target'), '_blank', `IDE action must open a new tab: ${href}`);
}
const exploreNav = select(home, 'nav', 'aria-label', 'Explore Estragon');
assert(exploreNav);
for (const link of elements(exploreNav).filter(node => node.tagName === 'a')) {
  assert(text(link).trimEnd().endsWith(attr(link, 'href')?.startsWith('#') ? '↓' : '→'), 'Incorrect explore arrow');
}
for (const route of ['/demos/go-do/', '/demos/counter/']) {
  const source = pages.get(route)!.nodes.find(node => node.tagName === 'a' && attr(node, 'data-analytics-demo-source') !== undefined);
  assert(source && attr(source, 'target') === '_blank', `Demo source must open in a new tab: ${route}`);
}
for (const href of [
  'https://github.com/papercraftgames/Estragon/blob/main/docs/GOGO_LANGUAGE.md',
  'https://github.com/papercraftgames/Estragon/blob/main/examples/counter/Counter.gogo',
  'https://github.com/papercraftgames/Estragon/blob/main/examples/counter/Counter.tscn',
  'https://www.npmjs.com/package/@papercraftgames/estragon',
]) {
  assert.equal(attr(select(home, 'a', 'href', href)!, 'target'), '_blank', `Featured reference must open in a new tab: ${href}`);
}
for (const href of ['https://github.com/papercraftgames/estragon-ide/releases', 'https://github.com/papercraftgames/estragon-ide', ideOrigin, '/' + ideAsset]) {
  assert(select(ideNodes, 'a', 'href', href), `Missing IDE showcase link: ${href}`);
}
const ideImage = select(ideNodes, 'img', 'src', '/' + ideAsset);
assert(ideImage && attr(ideImage, 'alt') === 'Estragon IDE dark workspace with a live 3D scene, node hierarchy, transform handles and property inspector.');
assert.equal(attr(ideImage, 'width'), '1440');
assert.equal(attr(ideImage, 'height'), '900');
for (const [route, { nodes }] of pages) {
  const nav = select(nodes, 'nav', 'aria-label', 'Main navigation');
  assert(nav && select(elements(nav), 'a', 'href', '/#ide'), `Missing IDE navigation on ${route}`);
}
const showcase = pages.get('/demos/')!.nodes;
for (const route of demoRoutes.slice(1)) assert(select(showcase, 'a', 'href', route), `Missing demo link: ${route}`);
const goDo = pages.get('/demos/go-do/')!.nodes;
assert(select(goDo, 'a', 'href', `https://github.com/papercraftgames/estragon-demos/tree/${goDoRevision}/go-do`));
assert(select(goDo, 'img', 'src', '/demos/media/go-do-workspace.png'));
const goDoRecipe = select(goDo, 'div', 'data-run-recipe', 'go-do');
assert(goDoRecipe);
const goDoRecipeCode = select(elements(goDoRecipe), 'code', 'data-copy-target', '');
assert(goDoRecipeCode && text(goDoRecipeCode) === goDoRun());
assert(select(elements(goDoRecipe), 'button', 'data-copy-button', 'Go Do commands'));
assert(select(goDo, 'a', 'href', `${goDoInstructions}#run-from-source`));
const counter = pages.get('/demos/counter/')!.nodes;
assert(select(counter, 'a', 'href', '/examples/counter/#run-this-scene'));
assert(select(counter, 'counter-stage', 'data-player', '/demos/play/counter/'));
for (const { nodes } of pages.values()) assert(!nodes.some(node => node.tagName === 'iframe'), 'Demo must launch on demand');
const webShell = elements(parse(read('demos/play/counter/index.html')));
assert(!read('demos/play/counter/index.html').includes('googletagmanager.com'));
assert(select(webShell, 'script', 'src', 'index.js'));
assert(select(webShell, 'canvas', 'tabindex', '0'));
for (const [name, code] of Object.entries(counterExcerpts(read('examples/counter/Counter.gogo', repo)))) {
  const pre = select(home, 'pre', 'data-excerpt', name);
  assert(pre, `Missing homepage excerpt: ${name}`);
  assert.equal(text(pre), code);
}
const view = select(home, 'pre', 'data-excerpt', 'view')!;
assert(elements(view).some(node => node.tagName === 'span' && text(node) === 'Entry' && attr(node, 'style')),
  'GGX tags must be highlighted as tags');

const { command, pluginSettings } = installationExamples(read('README.md', repo));
const commandBlock = select(home, 'div', 'data-copy-command', '');
assert(commandBlock);
const commandCode = elements(commandBlock).find(node => node.tagName === 'code');
assert(commandCode);
assert.equal(text(commandCode), packageInstall(command));
const settings = select(home, 'pre', 'data-plugin-settings', '');
assert(settings);
assert.equal(text(settings), pluginSettings);

console.log(`Verified ${output.size} public files (${artifactBytes} bytes), ${pages.size} pages, ${links} links/assets, ${snippets} pinned excerpts, and ${examples} native examples.`);
