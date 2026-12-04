import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { parse, type DefaultTreeAdapterTypes as HTML } from 'parse5';
import { counterExcerpts, installationExamples } from '../src/lib/repository-source.ts';

const repo = new URL('../../', import.meta.url);
const dist = new URL('../dist/', import.meta.url);
const site = 'https://estragon.papercraft.games';
const read = (path: string, from = dist) => readFileSync(new URL(path, from), 'utf8');
const document = parse(read('index.html'));

function elements(root: HTML.ParentNode): HTML.Element[] {
  return root.childNodes.flatMap(node => 'tagName' in node ? [node, ...elements(node)] : []);
}

function text(node: HTML.ChildNode): string {
  if ('value' in node) return node.value;
  return 'childNodes' in node ? node.childNodes.map(text).join('') : '';
}

const nodes = elements(document);
const attr = (node: HTML.Element, name: string) => node.attrs.find(item => item.name === name)?.value;
const select = (tag: string, name: string, value: string) =>
  nodes.find(node => node.tagName === tag && attr(node, name) === value);

const files = readdirSync(dist, { recursive: true, withFileTypes: true });
assert(files.every(file => file.isFile() || file.isDirectory()), 'Artifact must contain regular files');
const output = new Set(files.filter(file => file.isFile()).map(file =>
  file.parentPath.endsWith('/_astro') ? `_astro/${file.name}` : file.name));
assert.deepEqual(files.filter(file => file.isDirectory()).map(file => file.name), ['_astro']);

const expected = [
  /^index\.html$/,
  /^london_README\.txt$/,
  /^threshold\.svg$/,
  /^_astro\/Estragon Centered Logo\.[\w-]+\.png$/,
  /^_astro\/Estragon Horizontal Logo Black\.[\w-]+\.svg$/,
  /^_astro\/LondonTwo\.[\w-]+\.ttf$/,
  /^_astro\/index\.[\w-]+\.css$/,
  /^_astro\/CopyCommand\.[\w.-]+\.js$/,
];
assert.equal(output.size, expected.length, 'Unexpected artifact file count');
for (const pattern of expected) {
  assert.equal([...output].filter(file => pattern.test(file)).length, 1, `Missing or duplicate output: ${pattern}`);
}
for (const [pattern, path] of [
  [/Centered Logo/, 'Assets/Estragon%20Centered%20Logo.png'],
  [/Horizontal Logo/, 'Assets/Estragon%20Horizontal%20Logo%20Black.svg'],
  [/\.ttf$/, 'Assets/Fonts/LondonTwo.ttf'],
] as const) {
  const file = [...output].find(candidate => pattern.test(candidate))!;
  assert.deepEqual(readFileSync(new URL(file, dist)), readFileSync(new URL(path, repo)), file);
}
const referenceBytes = readFileSync(new URL('Assets/Website/estragon-threshold.html', repo));
const referenceHash = createHash('sha1').update(`blob ${referenceBytes.length}\0`).update(referenceBytes).digest('hex');
assert.equal(referenceHash, '1dc1488314ddd1c4778ad4beb3857d264fd7c0bb', 'Approved reference was edited');
const poster = referenceBytes.toString().match(/<svg class="threshold-art"[\s\S]*?<\/svg>/)?.[0];
assert.equal(read('threshold.svg').trimEnd(), poster?.replace(' class="threshold-art"', ''));

assert.equal(attr(select('link', 'rel', 'canonical')!, 'href'), `${site}/`);
assert.equal(attr(select('meta', 'property', 'og:url')!, 'content'), `${site}/`);
assert.equal(attr(select('meta', 'name', 'color-scheme')!, 'content'), 'light');
const headings = nodes.filter(node => node.tagName === 'h1');
assert.equal(headings.length, 1);
assert.equal(text(headings[0]).replace(/\s+/g, ' ').trim(), 'Build without waiting.');

const ids = nodes.flatMap(node => attr(node, 'id') ?? []);
assert.equal(new Set(ids).size, ids.length, 'Duplicate HTML IDs');
function checkLink(href: string) {
  const url = new URL(href, site);
  assert.equal(url.protocol, 'https:');
  if (url.origin === site) {
    const path = decodeURIComponent(url.pathname).slice(1) || 'index.html';
    assert(output.has(path), `Missing static link: ${href}`);
    if (url.hash) assert(ids.includes(url.hash.slice(1)), `Missing anchor: ${href}`);
  }
  const match = url.origin === 'https://github.com' &&
    url.pathname.match(/^\/papercraftgames\/Estragon\/(blob|tree)\/main\/(.+)$/);
  if (match) {
    const [, kind, path] = match;
    const anchor = url.hash.slice(1);
    assert.equal(statSync(new URL(path, repo)).isDirectory(), kind === 'tree', href);
    if (anchor) {
      const headings = read(path, repo).matchAll(/^#{1,6}\s+(.+)$/gm);
      assert([...headings].some(([, heading]) => heading.toLowerCase().replace(/[^\w\s-]/g, '').replace(/\s+/g, '-') === anchor),
        `Missing repository anchor: ${href}`);
    }
  }
}
for (const node of nodes) {
  for (const name of ['href', 'src']) {
    const value = attr(node, name);
    if (value !== undefined) checkLink(value);
  }
}
checkLink(attr(select('meta', 'property', 'og:image')!, 'content')!);
const css = read([...output].find(file => file.endsWith('.css'))!);
for (const [, url] of css.matchAll(/url\(["']?([^"')]+)["']?\)/g)) checkLink(url);

const excerpts = counterExcerpts(read('examples/counter/Counter.gogo', repo));
for (const [name, code] of Object.entries(excerpts)) {
  const pre = select('pre', 'data-excerpt', name);
  assert(pre, `Missing excerpt: ${name}`);
  assert.equal(text(pre), code);
}
const view = select('pre', 'data-excerpt', 'view')!;
assert(elements(view).some(node => node.tagName === 'span' && text(node) === 'Entry' && attr(node, 'style')),
  'GGX tags must be highlighted as tags');

const { command, pluginSettings } = installationExamples(read('README.md', repo));
const commandBlock = select('div', 'data-copy-command', '');
assert(commandBlock);
const commandCode = elements(commandBlock).find(node => node.tagName === 'code');
assert(commandCode);
assert.equal(text(commandCode), command);
const settings = select('pre', 'data-plugin-settings', '');
assert(settings);
assert.equal(text(settings), pluginSettings);

console.log(`Verified ${output.size} public files, homepage links, original brand assets and exact source excerpts.`);
