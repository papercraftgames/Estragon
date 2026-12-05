import assert from 'node:assert/strict';
import { chromium } from 'playwright';

const [baseURL] = process.argv.slice(2);
assert(baseURL, 'Pass the website preview or deployed URL.');
const browser = await chromium.launch({ channel: 'chrome' });
try {
  const context = await browser.newContext({
    baseURL,
    permissions: ['clipboard-read', 'clipboard-write'],
    reducedMotion: 'reduce',
  });
  const page = await context.newPage();
  const errors: string[] = [];
  page.on('pageerror', error => errors.push(error.message));

  const manifest = await (await context.request.get('/docs/source-manifest.json')).json();
  const examples = manifest.pages.filter((page: { example?: object }) => page.example);
  assert.equal(examples.length, 9);
  const routes = [
    { route: '/demos/go-do/#run', subject: 'Go Do commands', name: 'Copy Go Do commands' },
    ...examples.map((page: { route: string, example: { scene: string } }) => ({
      route: page.route + '#run-this-scene', scene: page.example.scene, subject: 'Scene commands', name: 'Copy scene commands',
    })),
    { route: '/#start', subject: 'Command', name: 'Copy command' },
  ];

  for (const width of [320, 1440]) {
    await page.setViewportSize({ width, height: 900 });
    for (const { route, scene, subject, name } of routes) {
      assert.equal((await page.goto(route))?.status(), 200, route);
      await page.evaluate(() => document.fonts.ready.then(() => undefined));
      assert(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), route);
      const recipe = page.locator('[data-copy-command]');
      const code = (await recipe.locator('[data-copy-target]').textContent())!;
      assert(code.startsWith('(\n  set -e'), route);
      if (scene) assert(code.includes(`res://${scene}`), route);
      const button = recipe.getByRole('button', { name, exact: true });
      await button.focus();
      await page.keyboard.press('Enter');
      await recipe.getByRole('status').getByText(`${subject} copied.`, { exact: true }).waitFor();
      assert.equal(await page.evaluate(() => navigator.clipboard.readText()), code, route);
    }
  }

  assert.equal((await page.goto('/demos/counter/'))?.status(), 200);
  assert.equal(await page.locator('iframe').count(), 0);
  await page.getByRole('link', { name: 'native Counter commands' }).click();
  await page.waitForURL('**/examples/counter/#run-this-scene');
  assert.equal((await page.goto('/docs/get-started/'))?.status(), 200);
  await page.getByRole('link', { name: 'copyable install block' }).click();
  await page.waitForURL('**/#start');
  assert.deepEqual(errors, []);

  const blocked = await browser.newContext({ baseURL });
  await blocked.addInitScript(() => {
    Object.defineProperty(navigator, 'clipboard', { value: undefined });
  });
  const fallback = await blocked.newPage();
  await fallback.goto('/demos/go-do/#run');
  const recipe = fallback.locator('[data-run-recipe="go-do"]');
  await recipe.getByRole('button', { name: 'Copy Go Do commands' }).click();
  await recipe.getByRole('status').getByText('Go Do commands selected. Use your copy shortcut.').waitFor();
  assert.equal(await fallback.evaluate(() => window.getSelection()?.toString()), await recipe.locator('code').textContent());
  console.log('Go Do, nine tutorials, and homepage: whole-block clipboard and 320/1440 px reflow passed. Counter and install links and selection fallback passed.');
} finally {
  await browser.close();
}
