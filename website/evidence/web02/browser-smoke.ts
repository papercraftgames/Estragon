import assert from 'node:assert/strict';
import { chromium, webkit } from 'playwright';
import { AxeBuilder } from '@axe-core/playwright';

const baseURL = 'http://127.0.0.1:4321';
const chrome = await chromium.launch({ channel: 'chrome' });
const context = await chrome.newContext({ baseURL, colorScheme: 'dark', reducedMotion: 'reduce' });
const page = await context.newPage();
const errors: string[] = [];
page.on('pageerror', error => errors.push(error.message));
page.on('response', response => {
  if (response.status() >= 400) errors.push(`${response.status()} ${response.url()}`);
});

const samples = [
  { path: '/docs/', name: 'guides', width: 1440 },
  { path: '/api/', name: 'api', width: 1440 },
  { path: '/docs/ggx/', name: 'ggx', width: 1440 },
  { path: '/api/layout/', name: 'layout', width: 768 },
  { path: '/docs/', name: 'guides', width: 390 },
  { path: '/api/', name: 'api', width: 390 },
  { path: '/api/choices/', name: 'choices', width: 320 },
];

for (const { path, name, width } of samples) {
  await page.setViewportSize({ width, height: 900 });
  assert.equal((await page.goto(path))?.status(), 200);
  const layout = await page.evaluate(async () => {
    await document.fonts.ready;
    return {
      overflow: document.documentElement.scrollWidth > innerWidth,
      light: getComputedStyle(document.body).backgroundColor === 'rgb(255, 255, 255)',
      font: [...document.fonts].some(face => face.family === 'LondonTwo' && face.status === 'loaded'),
    };
  });
  assert.deepEqual(layout, { overflow: false, light: true, font: true }, path);
  assert.equal(await page.getByRole('heading', { level: 1 }).count(), 1);
  const report = await new AxeBuilder({ page })
    .withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa']).analyze();
  assert.deepEqual(report.violations.map(item => [item.id, item.nodes.map(node => node.target)]), []);
  await page.screenshot({ path: `${name}-${width}.png`, fullPage: true });
  console.log(`Chrome ${width}px ${path}: reflow, LondonTwo, light scheme and axe passed`);
}

await page.setViewportSize({ width: 320, height: 900 });
await page.goto('/');
assert.equal(await page.getByRole('heading', { level: 1, name: 'Build without waiting.' }).count(), 1);
const mainNav = page.getByRole('navigation', { name: 'Main navigation' });
await mainNav.getByRole('link', { name: 'Docs', exact: true }).click();
assert.equal(new URL(page.url()).pathname, '/docs/');
await mainNav.getByRole('link', { name: 'API', exact: true }).click();
assert.equal(new URL(page.url()).pathname, '/api/');
await page.keyboard.press('Tab');
assert(await page.getByRole('link', { name: 'Skip to content' }).evaluate(link => document.activeElement === link));
await page.keyboard.press('Enter');
assert.equal(await page.evaluate(() => document.activeElement?.id), 'main');

const menu = page.locator('.documentation-mobile');
const summary = menu.locator('summary');
await summary.focus();
await page.keyboard.press('Enter');
assert.equal(await menu.getAttribute('open'), '');
await menu.getByRole('link', { name: 'Input and choices' }).press('Enter');
assert.equal(new URL(page.url()).pathname, '/api/choices/');
await page.getByRole('navigation', { name: 'On this page' }).getByRole('link', { name: 'Input', exact: true }).click();
assert.equal(new URL(page.url()).hash, '#input');
await page.locator('a[rel=next]').click();
assert.equal(new URL(page.url()).pathname, '/api/numeric/');
await page.locator('a[rel=prev]').click();
assert.equal(new URL(page.url()).pathname, '/api/choices/');
await mainNav.getByRole('link', { name: 'Demos' }).click();
assert.equal(new URL(page.url()).pathname, '/');
assert.equal(new URL(page.url()).hash, '#demo');

await page.goto('/api/layout/');
await page.addStyleTag({ content: 'html { font-size: 200%; }' });
assert(await page.evaluate(() => document.documentElement.scrollWidth === innerWidth));
assert.deepEqual(errors, []);
console.log(`Chrome ${chrome.version()}: homepage transitions, skip focus, keyboard disclosure, TOC, previous/next, and 200% text reflow passed`);
await chrome.close();

const safari = await webkit.launch();
const mobile = await safari.newPage({ baseURL, viewport: { width: 390, height: 844 }, javaScriptEnabled: false });
assert.equal((await mobile.goto('/docs/get-started/'))?.status(), 200);
await mobile.getByRole('link', { name: 'full plugin path' }).click();
assert.equal(new URL(mobile.url()).hash, '#enable-plugin');
assert.match((await mobile.locator('[data-excerpt=enable-plugin]').textContent())!, /node_modules\/@papercraftgames\/estragon/);
await mobile.locator('.documentation-mobile summary').click();
assert(await mobile.locator('.documentation-mobile').getByRole('link', { name: 'GGX composition' }).isVisible());
console.log(`WebKit ${safari.version()}: mobile installation excerpts and disclosure passed with JavaScript disabled`);
await safari.close();
