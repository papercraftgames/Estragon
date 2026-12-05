import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { chromium } from 'playwright';

const [preview, tagFile, mode] = process.argv.slice(2);
assert(preview && tagFile, 'Pass a local preview URL and a downloaded public GTM script.');
assert.equal(new URL(preview).hostname, '127.0.0.1');
const canonical = 'https://estragon.papercraft.games';
const container = 'GTM-KSP6B8XZ';
const measurement = 'G-8P9KBTDGF7';
const marker = 'web06-synthetic-private';
const browser = await chromium.launch({ channel: 'chrome' });
try {
  const context = await browser.newContext({
    serviceWorkers: 'block',
    permissions: ['clipboard-read', 'clipboard-write'],
  });
  const hostname = new URL(canonical).hostname;
  const parentCookies = [
    { name: '_ga', value: 'GA1.1.123456789.1700000000', domain: '.papercraft.games', path: '/', secure: true },
    { name: '_ga_PARENTTEST', value: 'parent-site-test', domain: '.papercraft.games', path: '/', secure: true },
  ];
  await context.addCookies(parentCookies);
  const isParentFixture = (cookie: { name: string; value: string; domain: string; path: string }) =>
    parentCookies.some(parent => parent.name === cookie.name && parent.value === cookie.value &&
      parent.domain === cookie.domain && parent.path === cookie.path);
  const checkParentCookies = async () => {
    assert.equal((await context.cookies()).filter(isParentFixture).length, parentCookies.length,
      'Parent-site cookies must remain untouched');
  };
  const hits: URLSearchParams[] = [];
  let tagRequests = 0;
  await context.route('**/*', async route => {
    const request = route.request();
    const url = new URL(request.url());
    if (url.origin === canonical) {
      return route.fulfill({ response: await route.fetch({
        url: preview + url.pathname + url.search, maxRedirects: 0,
      }) });
    }
    if (url.href === `https://www.googletagmanager.com/gtm.js?id=${container}`) {
      tagRequests++;
      return route.fulfill({ contentType: 'text/javascript', body: readFileSync(tagFile) });
    }
    if (url.pathname.endsWith('/collect')) {
      for (const line of request.postData()?.split('\n') ?? ['']) {
        hits.push(new URLSearchParams([...url.searchParams, ...new URLSearchParams(line)]));
      }
      return route.fulfill({ status: 204, headers: { 'access-control-allow-origin': '*' } });
    }
    return route.abort();
  });

  const page = await context.newPage();
  const waitFor = async (name: string) => {
    for (let attempt = 0; attempt < 80; attempt++) {
      const hit = hits.find(item => item.get('en') === name);
      if (hit) return hit;
      await page.waitForTimeout(250);
    }
    assert.fail(`No intercepted ${name} request`);
  };
  await page.goto(`${canonical}/?utm_source=github&utm_medium=email&utm_campaign=${marker}&email=${marker}#${marker}`, {
    referer: `https://github.com/${marker}?email=${marker}`,
  });
  await page.getByRole('dialog').waitFor();
  assert.equal(tagRequests, 0);
  assert.equal(hits.length, 0);
  await checkParentCookies();

  await page.getByRole('button', { name: 'Allow analytics' }).click();
  const pageView = await waitFor('page_view');
  const section = await waitFor('section_view');
  assert.equal(section.get('tid'), measurement);
  assert.equal(section.get('ep.section_id'), 'hero');
  assert(!section.toString().includes(marker));
  // Activate without scrolling the page. Incoming depth hits from earlier
  // Playwright auto-scrolls otherwise overlap the withdrawal observation.
  const copyCommand = () => page.getByRole('button', { name: 'Copy command', exact: true })
    .evaluate((button: HTMLButtonElement) => button.click());
  await copyCommand();
  await page.getByText('Command copied.', { exact: true }).waitFor();
  const copy = await waitFor('source_copy');
  assert.equal(copy.get('tid'), measurement);
  assert.equal(copy.get('dl'), canonical + '/');
  assert.equal(copy.get('dr'), 'https://github.com/');
  assert.equal(copy.get('cs'), 'github');
  assert.equal(copy.get('cm'), 'email');
  assert.equal(copy.get('cn'), null);
  assert.equal(copy.get('ep.copy_type'), 'install');
  assert.equal(copy.get('ep.copy_outcome'), 'success');
  assert.equal(copy.get('ep.page_type'), 'home');
  assert.equal(copy.get('ep.canonical_path'), '/');
  assert(!copy.toString().includes(marker));
  assert.equal(copy.get('npa'), '1');
  assert.equal(tagRequests, 1);
  assert.equal(hits.filter(item => item.get('en') === 'page_view').length, 1);
  assert.equal(pageView.get('tid'), measurement);

  const documentedCookie = (name: string) => /^estragon_ga(?:_[A-Z0-9]+)?$/i.test(name);
  const isScoped = (cookie: { name: string; domain: string; path: string }) =>
    documentedCookie(cookie.name) && cookie.domain.replace(/^\./, '') === hostname && cookie.path === '/';
  const cookies = await context.cookies();
  const wrongCookies = cookies.filter(cookie => /^(_ga(?:_|$)|estragon_ga)/.test(cookie.name) &&
    !isParentFixture(cookie) && !isScoped(cookie));
  assert(cookies.some(isScoped), 'The real destination should create a scoped analytics cookie after grant');
  const uncleanView = pageView.get('dl') !== canonical + '/' || pageView.get('dr') !== 'https://github.com/' ||
    pageView.toString().includes(marker) || pageView.get('ep.page_type') !== 'home';
  const unsafeHits = hits.filter(hit => hit.toString().includes(marker));

  await page.getByRole('button', { name: 'Privacy settings' })
    .evaluate((button: HTMLButtonElement) => button.click());
  const hitsBeforeWithdrawal = hits.length;
  await Promise.all([
    page.waitForEvent('load'),
    page.getByRole('button', { name: 'Decline analytics' })
      .evaluate((button: HTMLButtonElement) => button.click()),
  ]);
  await copyCommand();
  await page.waitForTimeout(1000);
  assert.equal(tagRequests, 1);
  assert.deepEqual(hits.slice(hitsBeforeWithdrawal).map(hit => hit.get('en')), [],
    'No collection on withdrawal or after the denied reload');
  assert(!(await context.cookies()).some(isScoped));
  await checkParentCookies();

  console.log('Real GTM code produced one page_view and sanitized section_view and source_copy to the confirmed destination. All requests intercepted.');
  console.log(`Automatic page view context safe: ${!uncleanView}. Unexpected GA cookie names/domains: ${wrongCookies.map(cookie => `${cookie.name}@${cookie.domain}`).join(', ') || 'none'}.`);
  if (mode === '--require-privacy') {
    assert(!uncleanView, 'The destination page view lacks sanitized context. Review its initialization settings.');
    assert.equal(unsafeHits.length, 0, 'The destination included synthetic sensitive inputs in a collection request');
    assert.equal(wrongCookies.length, 0, 'The destination wrote cookies outside the scoped Estragon prefix/domain.');
  }
} finally {
  await browser.close();
}
