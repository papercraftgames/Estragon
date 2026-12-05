import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { chromium, webkit } from 'playwright';
import { AxeBuilder } from '@axe-core/playwright';

const root = process.argv[2];
assert(root, 'Pass the Estragon checkout path');
const baseURL = 'http://127.0.0.1:4321';
const chrome = await chromium.launch({ channel: 'chrome' });
const context = await chrome.newContext({ baseURL, colorScheme: 'dark', reducedMotion: 'reduce' });
const page = await context.newPage();
const errors: string[] = [];
page.on('pageerror', error => errors.push(error.message));
page.on('response', response => {
  if (response.status() >= 400) errors.push(`${response.status()} ${response.url()}`);
});

const views = [
  ['catalogue', '/examples/', 1440],
  ['counter', '/examples/counter/', 1440],
  ['values', '/examples/value-controls/', 768],
  ['catalogue', '/examples/', 390],
  ['counter', '/examples/counter/', 390],
  ['grid', '/examples/responsive-grid/', 320],
  ['spatial', '/examples/spatial-adapters/', 390],
] as const;
for (const [label, path, width] of views) {
  await page.setViewportSize({ width, height: 900 });
  assert.equal((await page.goto(path))?.status(), 200);
  await page.evaluate(() => document.fonts.ready.then(() => undefined));
  assert.equal(await page.getByRole('heading', { level: 1 }).count(), 1);
  assert(await page.evaluate(() =>
    document.documentElement.scrollWidth <= innerWidth && getComputedStyle(document.body).backgroundColor === 'rgb(255, 255, 255)'));
  const image = page.locator('.example-capture img');
  if (await image.count()) {
    await image.scrollIntoViewIfNeeded();
    assert(await image.evaluate(async (node: HTMLImageElement) => {
      await node.decode();
      return node.naturalWidth > 0;
    }));
  }
  await page.screenshot({ path: `web03-${label}-${width}.png`, fullPage: true });
  const report = await new AxeBuilder({ page }).withTags(['wcag2a','wcag2aa','wcag21a','wcag21aa']).analyze();
  assert.deepEqual(report.violations.map(item => [item.id, item.nodes.map(node => node.target)]), []);
  console.log(`Chrome ${width}px ${path}: render, reflow, native capture and axe passed`);
}

await page.setViewportSize({ width: 390, height: 900 });
await page.goto('/');
const nav = page.getByRole('navigation', { name: 'Main navigation' });
await nav.getByRole('link', { name: 'Examples', exact: true }).click();
assert.equal(new URL(page.url()).pathname, '/examples/');
await page.getByRole('link', { name: 'Run the Counter', exact: true }).last().click();
assert.equal(new URL(page.url()).pathname, '/examples/counter/');
await page.keyboard.press('Tab');
assert(await page.getByRole('link', { name: 'Skip to content' }).evaluate(link => link === document.activeElement));
await page.keyboard.press('Enter');
assert.equal(await page.evaluate(() => document.activeElement?.id), 'main');

const run = page.getByRole('navigation', { name: 'On this page' }).getByRole('link', { name: 'Run this scene' });
await run.click();
assert.equal(new URL(page.url()).hash, '#run-this-scene');
const menu = page.locator('.documentation-mobile');
await menu.locator('summary').focus();
await page.keyboard.press('Enter');
assert.equal(await menu.getAttribute('open'), '');
await menu.getByRole('link', { name: 'Compose native nodes', exact: true }).press('Enter');
assert.equal(new URL(page.url()).pathname, '/examples/native-composition/');
await page.locator('a[rel=prev]').click();
assert.equal(new URL(page.url()).pathname, '/examples/counter/');

assert.match((await page.getByRole('link', { name: 'View Counter.tscn' }).getAttribute('href'))!,
  /\/blob\/[a-f0-9]{40}\/examples\/counter\/Counter\.tscn$/);
const full = page.locator('.example-full-source');
await page.getByRole('navigation', { name: 'On this page' }).getByRole('link', { name: 'Full Gogo source' }).click();
assert.equal(await full.getAttribute('open'), '');
const expected = readFileSync(resolve(root, 'examples/counter/Counter.gogo'), 'utf8');
assert.equal(await full.locator('pre code').textContent(), expected);

await context.grantPermissions(['clipboard-read', 'clipboard-write'], { origin: baseURL });
await page.getByRole('button', { name: 'Copy full source' }).click();
await page.getByText('Source copied.', { exact: true }).waitFor();
assert.equal(await page.evaluate(() => navigator.clipboard.readText()), expected);

await page.evaluate(() => {
  navigator.clipboard.writeText = async () => { throw new Error('Clipboard denied'); };
});
await page.getByRole('button', { name: 'Copy full source' }).click();
await page.getByText('Source selected. Use your copy shortcut.', { exact: true }).waitFor();
// Native selection omits the terminal empty line. Clipboard API copies the exact file.
assert.equal(await page.evaluate(() => window.getSelection()?.toString()), expected.replace(/\n$/, ''));
await page.evaluate(() => window.getSelection()?.removeAllRanges());
await full.scrollIntoViewIfNeeded();
await page.screenshot({ path: 'web03-copy-390.png' });

await page.goto('/');
await page.getByRole('button', { name: 'Copy command' }).click();
await page.getByText('Command copied.', { exact: true }).waitFor();
assert.equal(await page.evaluate(() => navigator.clipboard.readText()),
  'yarn add --exact --ignore-scripts @papercraftgames/estragon@beta');

await page.setViewportSize({ width: 320, height: 900 });
await page.goto('/examples/text-and-scroll/');
await page.addStyleTag({ content: 'html { font-size: 200%; }' });
assert(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth));
assert.deepEqual(errors, []);
console.log(`Chrome ${chrome.version()}: navigation, native source links, keyboard focus, copy success/fallback, homepage copy and text reflow passed`);
await chrome.close();

const safari = await webkit.launch();
const mobile = await safari.newPage({ baseURL, viewport: { width: 390, height: 844 }, javaScriptEnabled: false });
assert.equal((await mobile.goto('/examples/counter/'))?.status(), 200);
await mobile.locator('.example-full-source summary').click();
assert(await mobile.getByRole('link', { name: 'Open complete Gogo file' }).isVisible());
assert.equal(await mobile.locator('pre[data-excerpt=full-source] code').textContent(), expected);
assert(!(await mobile.getByRole('button', { name: 'Copy full source' }).isVisible()));
await mobile.locator('.documentation-mobile summary').click();
assert(await mobile.locator('.documentation-mobile').getByRole('link', { name: 'Arrange native 3D geometry' }).isVisible());
console.log(`WebKit ${safari.version()}: readable full source and mobile navigation with JavaScript disabled passed`);
await safari.close();
