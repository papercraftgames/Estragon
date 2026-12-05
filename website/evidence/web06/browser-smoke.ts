import assert from 'node:assert/strict';
import { join } from 'node:path';
import { chromium, type Page } from 'playwright';
import { AxeBuilder } from '@axe-core/playwright';

const [preview, screenshots] = process.argv.slice(2);
assert(preview && screenshots, 'Pass the flagged local preview URL and a capture directory.');
const canonical = 'https://estragon.papercraft.games';
const browser = await chromium.launch({
  channel: 'chrome',
  args: ['--enable-webgl', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'],
});
type LayerEntry = { 0?: string; 1?: string; 2?: Record<string, unknown>; event?: string };
const measurementId = 'G-8P9KBTDGF7';

try {
  let loads = 0;
  let failTag = false;
  let player: 'real' | 'timeout' | 'error' = 'real';
  const context = await browser.newContext({ permissions: ['clipboard-read', 'clipboard-write'] });
  await context.route('**/*', async route => {
    const url = new URL(route.request().url());
    if (url.origin === 'https://www.googletagmanager.com') {
      assert.equal(url.pathname, '/gtm.js');
      assert.equal(url.search, '?id=GTM-KSP6B8XZ');
      loads++;
      if (failTag) await route.abort();
      else await route.fulfill({ contentType: 'text/javascript', body: 'window.mockContainerLoaded = true;' });
      return;
    }
    if (url.origin !== canonical && url.origin !== preview) return route.abort();
    if (url.origin === preview) return route.continue();
    if (player !== 'real' && url.pathname === '/demos/play/counter/') {
      return route.fulfill({
        contentType: 'text/html',
        body: player === 'error' ? '<script>parent.postMessage({counter:"error", secret:"injected"},location.origin)</script>' : '<p>Waiting</p>',
      });
    }
    return route.fulfill({ response: await route.fetch({ url: preview + url.pathname + url.search }) });
  });
  const page = await context.newPage();
  page.setDefaultTimeout(15_000);
  const layer = (p = page) => p.evaluate(() => (window as Window & { dataLayer?: unknown[] }).dataLayer ?? []);
  const events = async (name: string, p = page) => (await layer(p) as LayerEntry[])
    .filter(item => item[0] === 'event' && item[1] === name)
    .map(item => {
      assert.equal(item[2]?.send_to, measurementId);
      return item[2]!;
    });
  const singleBootstrap = async () => {
    const entries = await layer() as LayerEntry[];
    assert.equal(entries.filter(item => item.event === 'gtm.js').length, 1);
    assert(!entries.some(item => item[0] === 'config' || item.event === 'estragon_page_view'));
    assert.equal((await events('page_view')).length, 0, 'The destination owns the automatic page view');
  };
  const openPrivacy = () => page.getByRole('button', { name: 'Privacy settings' }).click();
  const allow = () => page.getByRole('button', { name: 'Allow analytics' }).click();
  const decline = () => page.getByRole('button', { name: 'Decline analytics' }).click();

  await page.goto(preview);
  assert.deepEqual(await layer(), []);
  assert.equal(loads, 0);
  assert.equal(await page.getByRole('button', { name: 'Privacy settings' }).count(), 0);

  await page.setViewportSize({ width: 360, height: 750 });
  await page.goto(canonical + '/?utm_source=github&utm_medium=email&utm_campaign=private-token&email=private-token#bogus', {
    referer: 'https://github.com/private-token?email=private-token',
  });
  await page.getByRole('dialog').waitFor();
  await page.screenshot({ path: join(screenshots, 'privacy-mobile.png') });
  assert(await page.evaluate(() => innerWidth >= document.documentElement.scrollWidth));
  const report = await new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa']).analyze();
  assert.deepEqual(report.violations.map(item => item.id), []);
  const commands = await layer() as Record<string, unknown>[];
  assert.equal(commands.length, 1);
  assert.equal(commands[0][0], 'consent');
  assert.equal(commands[0][1], 'default');
  assert.deepEqual(commands[0][2], {
    analytics_storage: 'denied', ad_storage: 'denied', ad_user_data: 'denied', ad_personalization: 'denied',
  });
  await page.locator('a[href="#start"]').first().click();
  await page.evaluate(() => window.scrollTo(0, document.body.scrollHeight));
  await page.getByRole('button', { name: 'Copy command', exact: true }).click();
  assert.equal((await layer()).length, 1);
  assert.equal(loads, 0);
  await decline();
  await page.reload();
  assert.equal(await page.getByRole('dialog').count(), 0);
  assert.equal(loads, 0);

  await page.setViewportSize({ width: 1440, height: 900 });
  await page.evaluate(() => history.replaceState(null, '', '/?utm_source=github&utm_medium=email&utm_campaign=private-token&email=private-token'));
  await page.evaluate(() => window.scrollTo(0, 0));
  await openPrivacy();
  await page.evaluate(() => window.scrollTo(0, 0));
  await page.screenshot({ path: join(screenshots, 'privacy-desktop.png') });
  await allow();
  await page.waitForFunction(() => (window as Window & { mockContainerLoaded?: boolean }).mockContainerLoaded);
  assert.equal(loads, 1);
  const granted = await layer() as Record<string, unknown>[];
  assert.equal(granted[1][0], 'consent');
  assert.deepEqual(granted[1][2], {
    analytics_storage: 'granted', ad_storage: 'denied', ad_user_data: 'denied', ad_personalization: 'denied',
  });
  await singleBootstrap();
  const settings = granted.find(entry => entry[0] === 'set')?.[1] as Record<string, unknown>;
  assert.equal(settings.campaign_source, 'github');
  assert.equal(settings.campaign_medium, 'email');
  assert.equal(settings.campaign_name, undefined);
  assert.equal(settings.page_location, canonical + '/');
  assert.equal(settings.page_type, 'home');
  assert.deepEqual(await page.evaluate(() => (window as Window & { estragonAnalytics?: object }).estragonAnalytics),
    { canonical_path: '/', content_slug: 'home', page_type: 'home', page_location: canonical + '/', page_referrer: 'https://github.com/',
      campaign_source: 'github', campaign_medium: 'email', cookie_prefix: 'estragon',
      cookie_domain: 'estragon.papercraft.games', cookie_path: '/', allow_google_signals: false,
      allow_ad_personalization_signals: false });
  assert(!JSON.stringify(granted).includes('private-token'));
  assert.equal((await events('source_copy')).length, 0);
  await page.locator('[data-analytics-section="hero"]').scrollIntoViewIfNeeded();
  await page.waitForFunction(() => (window as Window & { dataLayer: LayerEntry[] }).dataLayer
    .some(entry => entry[0] === 'event' && entry[1] === 'section_view' && entry[2]?.section_id === 'hero'));
  await page.getByRole('button', { name: 'Copy command', exact: true }).focus();
  await page.keyboard.press('Enter');
  await page.getByText('Command copied.', { exact: true }).waitFor();
  assert.equal((await events('source_copy'))[0].copy_outcome, 'success');
  assert.equal((await events('source_copy'))[0].campaign_source, 'github');
  await page.evaluate(() => {
    const link = document.querySelector<HTMLAnchorElement>('a[href="#start"]')!;
    const child = link.querySelector('span')!;
    child.click();
    window.scrollTo(0, document.body.scrollHeight);
  });
  await page.waitForTimeout(850);
  assert.equal((await events('get_started_click')).length, 1);
  assert.equal((await events('scroll_depth')).filter(item => item.percent === 100).length, 1);
  console.log('Default denial, grant, sanitized page view, reading and install copy passed.');
  await page.evaluate(() => { scrollTo(0, 0); });
  await page.evaluate(() => { scrollTo(0, document.body.scrollHeight); });
  assert.equal((await events('scroll_depth')).filter(item => item.percent === 100).length, 1);

  await page.goto(canonical + '/examples/counter/#run-this-scene');
  await singleBootstrap();
  await page.locator('#run-this-scene').scrollIntoViewIfNeeded();
  await page.waitForTimeout(850);
  assert.equal((await events('run_instructions_view')).length, 1);
  await page.evaluate(() => { Object.defineProperty(navigator, 'clipboard', { value: undefined }); });
  await page.getByRole('button', { name: 'Copy scene commands' }).click();
  await page.getByText('Scene commands selected.', { exact: false }).waitFor();
  const copy = (await events('run_command_copy'))[0];
  assert.equal(copy.copy_outcome, 'selection_fallback');
  assert.equal(copy.recipe, 'checkout');
  assert.equal(copy.example_slug, 'counter');
  await page.locator('[data-analytics-snippet="full_source"] summary').click();
  await page.waitForTimeout(100);
  assert.equal((await events('snippet_expand')).length, 1);

  await page.goto(canonical + '/demos/go-do/#run');
  await page.getByRole('link', { name: 'Run Go Do in Godot' }).click();
  assert.equal((await events('local_run_click')).length, 1);
  await page.evaluate(() => {
    const link = document.querySelector<HTMLAnchorElement>('[data-analytics-demo-source]')!;
    link.target = '_blank';
    link.href += '?sensitive=private-token';
    link.click();
  });
  assert.equal((await events('demo_source_click')).length, 1);
  assert.equal(Object.hasOwn((await events('demo_source_click'))[0], 'destination_route'), false);
  assert(!JSON.stringify(await layer()).includes('private-token'));
  console.log('Native recipe visibility, copy fallback, snippet and demo source/run links passed.');
  for (const tab of context.pages()) if (tab !== page) await tab.close();
  await page.bringToFront();
  await page.goto(canonical + '/demos/counter/');
  const launch = page.getByRole('button', { name: 'Launch Counter' });
  await launch.click();
  await page.evaluate(() => window.postMessage({ counter: 'ready', secret: 'injected' }, location.origin));
  await page.getByText('Counter ready.', { exact: false }).waitFor();
  await singleBootstrap();
  assert.equal((await events('demo_launch')).length, 1);
  assert.equal((await events('demo_ready')).length, 1);
  assert.equal((await events('demo_launch'))[0].attempt, 'initial');
  assert.equal((await events('demo_ready'))[0].demo_slug, 'counter');
  const canvas = page.frameLocator('iframe').locator('canvas');
  assert.equal(await canvas.evaluate(node => 'dataLayer' in node.ownerDocument.defaultView!), false);
  await canvas.evaluate(node => {
    const frame = node.ownerDocument.defaultView!;
    frame.parent.postMessage({ counter: 'ready' }, frame.location.origin);
  });
  await canvas.click({ position: { x: 100, y: 175 } });
  await canvas.click({ position: { x: 100, y: 175 } });
  assert.equal((await events('demo_first_interaction')).length, 1);
  assert.equal((await events('demo_ready')).length, 1);
  await page.getByRole('button', { name: 'Fullscreen' }).click();
  await page.waitForFunction(() => document.fullscreenElement !== null);
  assert.equal((await events('demo_fullscreen')).length, 1);
  await page.evaluate(() => document.exitFullscreen());
  await canvas.focus();
  await page.keyboard.press('Escape');
  await launch.waitFor();
  assert.equal((await events('demo_close'))[0].close_reason, 'escape');
  assert.equal(typeof (await events('demo_close'))[0].active_ms, 'number');
  console.log('Real Counter ready, first trusted input, fullscreen and Escape passed.');

  player = 'error';
  await launch.click();
  await page.getByText('The browser Counter could not start.', { exact: false }).waitFor();
  assert.equal((await events('demo_error'))[0].error_category, 'load');
  assert.equal((await events('demo_launch'))[1].attempt, 'retry');
  player = 'timeout';
  await page.evaluate(() => {
    const timeout = window.setTimeout;
    window.setTimeout = (handler, delay, ...args: unknown[]) => timeout(handler, delay === 90_000 ? 900 : delay, ...args);
  });
  await launch.click();
  await page.getByText('The browser Counter could not start.', { exact: false }).waitFor();
  assert.equal((await events('demo_error'))[1].error_category, 'timeout');
  await launch.click();
  await page.getByRole('button', { name: 'Close Counter' }).click();
  assert.equal((await events('demo_close'))[1].close_reason, 'button');
  assert.equal(Object.hasOwn((await events('demo_close'))[1], 'active_ms'), false);
  assert.equal((await events('demo_error')).length, 2);
  assert(!JSON.stringify(await layer()).includes('injected'));
  const privacyCount = loads;
  await context.addCookies([
    { name: 'estragon_ga_TEST', value: 'test', url: canonical, secure: true },
    { name: '_ga', value: 'keep', url: canonical, secure: true },
  ]);
  await openPrivacy();
  await Promise.all([page.waitForEvent('load'), decline()]);
  assert.deepEqual((await context.cookies()).map(cookie => cookie.name), ['_ga']);
  assert.equal((await layer()).length, 1);
  assert.equal(loads, privacyCount);

  failTag = true;
  await openPrivacy();
  await allow();
  await page.getByRole('link', { name: 'Examples', exact: true }).first().click();
  await page.waitForURL('**/examples/');
  await singleBootstrap();
  assert.equal(await page.getByRole('heading', { level: 1 }).count(), 1);

  const beforeSignals = loads;
  const privateContext = await browser.newContext();
  // Use the same no-network mock for new browser contexts.
  await privateContext.route('**/*', async route => {
    const url = new URL(route.request().url());
    if (url.origin === 'https://www.googletagmanager.com') loads++;
    if (url.origin !== canonical) return route.abort();
    return route.fulfill({ response: await route.fetch({ url: preview + url.pathname }) });
  });
  await privateContext.addInitScript(() => {
    localStorage.setItem('estragon.analytics.v1', 'granted');
    Object.defineProperty(navigator, 'globalPrivacyControl', { value: true });
  });
  const privatePage = await privateContext.newPage();
  await privatePage.goto(canonical);
  assert.equal((await layer(privatePage)).length, 1);
  assert.equal(loads, beforeSignals);

  const staticContext = await browser.newContext({ javaScriptEnabled: false });
  const staticPage = await staticContext.newPage();
  await staticPage.goto(preview + '/demos/counter/');
  assert(await staticPage.getByRole('link', { name: 'Run in Godot' }).isVisible());
  assert.equal(await staticPage.getByRole('button', { name: 'Privacy settings' }).count(), 0);
  assert.equal(loads, beforeSignals);
  console.log('Consent, isolation, sanitized payloads, clipboard, reading, and actual Counter lifecycle passed.');
} finally {
  await browser.close();
}
