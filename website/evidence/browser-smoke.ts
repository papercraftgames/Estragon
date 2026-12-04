import assert from 'node:assert/strict';
import { pathToFileURL } from 'node:url';
import { chromium, webkit } from 'playwright';
import { AxeBuilder } from '@axe-core/playwright';

const baseURL = 'http://127.0.0.1:4321';
const reference = process.argv[2];
assert(reference, 'Pass the local path to the approved Threshold reference HTML');
const chrome = await chromium.launch({ channel: 'chrome' });
const context = await chrome.newContext({ baseURL, reducedMotion: 'reduce', colorScheme: 'dark' });
const page = await context.newPage();
const errors: string[] = [];
page.on('pageerror', error => errors.push(error.message));
page.on('response', response => {
  if (response.status() >= 400) errors.push(`${response.status()} ${response.url()}`);
});

async function checkLayout(width: number) {
  await page.setViewportSize({ width, height: 900 });
  await page.goto(pathToFileURL(reference).href);
  await page.screenshot({ path: `reference-${width}.png`, fullPage: true });
  assert.equal((await page.goto('/'))?.status(), 200);
  await page.evaluate(() => document.fonts.ready.then(() => true));
  assert.equal(await page.getByRole('heading', { level: 1, name: 'Build without waiting.' }).count(), 1);
  const geometry = await page.evaluate(() => {
    const poster = document.querySelector<HTMLImageElement>('.poster')!;
    return {
      reflows: document.documentElement.scrollWidth <= innerWidth,
      background: getComputedStyle(document.body).backgroundColor,
      font: [...document.fonts].some(face => face.family === 'LondonTwo' && face.status === 'loaded'),
      poster: poster.naturalWidth > 0,
      reducedMotion: matchMedia('(prefers-reduced-motion: reduce)').matches,
    };
  });
  assert.deepEqual(geometry, {
    reflows: true, background: 'rgb(255, 255, 255)', font: true, poster: true, reducedMotion: true,
  });
  await page.screenshot({ path: `implementation-${width}.png`, fullPage: true });
  await page.locator('summary').click();
  const report = await new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa']).analyze();
  assert.deepEqual(report.violations.map(item => [item.id, item.nodes.map(node => node.target)]), []);
  console.log(`Chrome ${width}px: render, light scheme, reflow, loaded assets and WCAG axe checks passed`);
}
for (const width of [320, 390, 768, 1024, 1440]) await checkLayout(width);

await page.goto('/');
await page.keyboard.press('Tab');
assert(await page.getByRole('link', { name: 'Skip to content' }).evaluate(link => document.activeElement === link));
assert.equal(await page.getByRole('link', { name: 'Skip to content' }).evaluate(link => getComputedStyle(link).outlineStyle), 'solid');
await page.keyboard.press('Enter');
assert.equal(await page.evaluate(() => document.activeElement?.id), 'main');
await page.getByRole('navigation', { name: 'Main navigation' }).getByRole('link', { name: 'Demos' }).click();
assert.equal(new URL(page.url()).hash, '#demo');
await page.getByRole('link', { name: 'Get started' }).click();
assert.equal(new URL(page.url()).hash, '#start');

const summary = page.locator('summary');
await summary.focus();
await page.keyboard.press('Enter');
assert(await page.locator('details').evaluate(details => details.open));
assert.match(await page.locator('[data-excerpt=imports]').innerText(), /const Entry = preload/);
await page.keyboard.press('Space');
assert(!(await page.locator('details').evaluate(details => details.open)));

await context.grantPermissions(['clipboard-read', 'clipboard-write'], { origin: baseURL });
await page.getByRole('button', { name: 'Copy command' }).click();
await page.getByText('Command copied.', { exact: true }).waitFor();
assert.equal(await page.getByRole('status').textContent(), 'Command copied.');
const command = 'yarn add --exact --ignore-scripts @papercraftgames/estragon@beta';
assert.equal(await page.evaluate(() => navigator.clipboard.readText()), command);
await page.evaluate(() => {
  navigator.clipboard.writeText = async () => { throw new Error('Clipboard denied'); };
});
await page.getByRole('button', { name: 'Copy command' }).click();
await page.getByText('Command selected. Use your copy shortcut.', { exact: true }).waitFor();
assert.match((await page.getByRole('status').textContent())!, /Command selected/);
assert.equal(await page.evaluate(() => window.getSelection()?.toString()), command);
await page.getByRole('link', { name: 'Estragon home' }).last().click();
assert.equal(new URL(page.url()).hash, '');
assert.deepEqual(errors, []);
console.log(`Chrome ${chrome.version()}`);
console.log('Chrome: skip link and focus, demo/install anchors, keyboard disclosure, clipboard and fallback passed');

const zoom = await context.newCDPSession(page);
await page.setViewportSize({ width: 640, height: 900 });
await zoom.send('Emulation.setPageScaleFactor', { pageScaleFactor: 2 });
assert(await page.evaluate(() => document.documentElement.scrollWidth === innerWidth));
await zoom.send('Emulation.setPageScaleFactor', { pageScaleFactor: 1 });
await page.setViewportSize({ width: 320, height: 900 });
await page.addStyleTag({ content: 'html { font-size: 200%; }' });
assert(await page.evaluate(() => document.documentElement.scrollWidth === innerWidth));
console.log('Chrome: 200% visual zoom and 200% root text size at 320px passed');
await chrome.close();

const safari = await webkit.launch();
const safariPage = await safari.newPage({ baseURL, viewport: { width: 390, height: 844 }, javaScriptEnabled: false });
assert.equal((await safariPage.goto('/'))?.status(), 200);
assert(await safariPage.getByRole('heading', { level: 1, name: 'Build without waiting.' }).isVisible());
assert(await safariPage.locator('.command code').isVisible());
assert(!(await safariPage.locator('.command button').isVisible()));
await safariPage.getByRole('link', { name: 'Get started' }).click();
assert.equal(new URL(safariPage.url()).hash, '#start');
await safari.close();
console.log(`WebKit ${safari.version()}:`);
console.log('WebKit: 390px native links, headline and selectable command with JavaScript disabled passed');
