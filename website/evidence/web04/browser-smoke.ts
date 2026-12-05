import assert from 'node:assert/strict';
import { mkdirSync } from 'node:fs';
import { join } from 'node:path';
import { chromium } from 'playwright';
import { AxeBuilder } from '@axe-core/playwright';

const [baseURL, output] = process.argv.slice(2);
assert(baseURL && output, 'Pass the local static site URL and a capture directory.');
mkdirSync(output, { recursive: true });
const browser = await chromium.launch({
  channel: 'chrome',
  args: ['--enable-webgl', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'],
});
const context = await browser.newContext({ baseURL, reducedMotion: 'reduce' });
const page = await context.newPage();
const errors: string[] = [];
const playerRequests: string[] = [];
page.on('pageerror', error => errors.push(error.message));
page.on('console', message => {
  if (message.type() === 'error') errors.push(message.text());
});
page.on('request', request => {
  const { pathname } = new URL(request.url());
  if (pathname.startsWith('/demos/play/')) playerRequests.push(pathname);
});

async function visit(path: string, width: number) {
  await page.setViewportSize({ width, height: 900 });
  assert.equal((await page.goto(path))?.status(), 200, path);
  await page.evaluate(async () => {
    await document.fonts.ready;
    await Promise.all(Array.from(document.images, image => {
      image.loading = 'eager';
      return image.decode();
    }));
  });
  assert.equal(await page.getByRole('heading', { level: 1 }).count(), 1);
  assert(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), path);
}

for (const [name, route] of [['home', '/'], ['catalogue', '/demos/'], ['go-do', '/demos/go-do/'], ['counter', '/demos/counter/']]) {
  for (const width of [1440, 390]) {
    await visit(route, width);
    const report = await new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa']).analyze();
    assert.deepEqual(report.violations.map(item => [item.id, item.nodes.map(node => node.target)]), [], route);
    await page.screenshot({ path: join(output, `${name}-${width}.png`), fullPage: true });
  }
}
assert.deepEqual(playerRequests, [], 'The player must not fetch assets before explicit launch');

await visit('/demos/', 1440);
await page.addStyleTag({ content: `
  .showcase-project:not(.showcase-counter) {
    display: grid;
    grid-template-columns: minmax(0, 1fr) minmax(0, 1.8fr);
    column-gap: 5vw;
    align-items: center;
  }
  .showcase-project-head { display: block; margin: 0; }
  .showcase-project-head h2 { margin-bottom: 1.25rem; }
` });
await page.screenshot({ path: join(output, 'layout-split-1440.png'), fullPage: true });

await visit('/', 320);
await page.keyboard.press('Tab');
assert.equal(await page.evaluate(() => document.activeElement?.textContent?.trim()), 'Skip to content');
await page.keyboard.press('Enter');
assert.equal(await page.evaluate(() => document.activeElement?.id), 'main');
const demos = page.getByRole('navigation', { name: 'Main navigation' }).getByRole('link', { name: 'Demos' });
await demos.focus();
await page.keyboard.press('Enter');
await page.waitForURL('**/demos/');
await page.getByRole('link', { name: 'Explore Go Do' }).focus();
await page.keyboard.press('Enter');
await page.waitForURL('**/demos/go-do/');
await page.getByRole('link', { name: 'Run Go Do in Godot' }).focus();
await page.keyboard.press('Enter');
await page.waitForURL('**/demos/go-do/#run');

for (const width of [1440, 390]) {
  await visit('/demos/counter/', width);
  const launch = page.getByRole('button', { name: 'Launch Counter' });
  await launch.focus();
  await page.keyboard.press('Enter');
  await page.getByText('Counter ready.', { exact: false }).waitFor({ timeout: 45_000 });
  assert.equal(await page.evaluate(() => crossOriginIsolated), false);
  const frame = page.frameLocator('iframe');
  const canvas = frame.locator('canvas');
  await canvas.scrollIntoViewIfNeeded();
  await canvas.evaluate(node => new Promise<void>(resolve => {
    const view = node.ownerDocument.defaultView!;
    view.requestAnimationFrame(() => view.requestAnimationFrame(() => resolve()));
  }));
  const box = await canvas.boundingBox();
  assert(box);
  const scale = Math.min(box.width / 500, box.height / 280);
  const countArea = { x: box.x + 24 * scale, y: box.y + 103 * scale, width: 148 * scale, height: 35 * scale };
  const zero = await page.screenshot({ clip: countArea });
  if (width === 1440) {
    await canvas.focus();
    await page.keyboard.press('Tab');
    await page.keyboard.press('Enter');
  } else {
    await canvas.click({ position: { x: Math.floor(box.width * .25), y: Math.floor(180 * scale) } });
  }
  await page.waitForTimeout(250);
  const incremented = await page.screenshot({ clip: countArea });
  assert(!zero.equals(incremented), `Counter text should update at ${width}px`);
  await page.screenshot({ path: join(output, `counter-playing-${width}.png`), fullPage: true });
  await canvas.click({ position: { x: Math.floor(box.width * .7), y: Math.floor(180 * scale) } });
  await page.waitForTimeout(250);
  assert(zero.equals(await page.screenshot({ clip: countArea })), 'Reset should restore Count: 0');
  if (width === 1440) {
    await page.getByRole('button', { name: 'Fullscreen' }).click();
    await page.waitForFunction(() => document.fullscreenElement !== null);
    await page.evaluate(() => document.exitFullscreen());
  }
  await canvas.focus();
  await page.keyboard.press('Escape');
  await page.getByText('The browser version downloads', { exact: false }).waitFor();
  assert.equal(await launch.evaluate(button => document.activeElement === button), true);
  assert.equal(await page.locator('iframe').count(), 0);
}
assert(playerRequests.includes('/demos/play/counter/index.wasm'));
assert(playerRequests.includes('/demos/play/counter/index.pck'));
assert.deepEqual(errors, []);
console.log('Chrome desktop and narrow reflow, axe, keyboard navigation, Counter launch/input/reset, fullscreen and return passed.');

await page.route('**/demos/play/counter/index.wasm', route => route.fulfill({ status: 404, body: 'Missing test asset' }));
await visit('/demos/counter/', 390);
await page.getByRole('button', { name: 'Launch Counter' }).click();
await page.getByText('The browser Counter could not start.', { exact: false }).waitFor({ timeout: 45_000 });
assert.equal(await page.locator('iframe').count(), 0);
assert.equal(await page.getByRole('link', { name: 'Run in Godot' }).getAttribute('href'), '/examples/counter/');
await page.screenshot({ path: join(output, 'counter-fallback-390.png'), fullPage: true });

const noScripts = await browser.newContext({ baseURL, javaScriptEnabled: false });
const fallback = await noScripts.newPage();
await fallback.goto('/demos/counter/');
assert(await fallback.getByText('To launch the browser demo', { exact: false }).isVisible());
assert(await fallback.getByRole('link', { name: 'Run in Godot' }).isVisible());
await browser.close();
console.log('Failed WASM load and disabled JavaScript both retain the native walkthrough.');
