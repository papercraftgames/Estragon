import { analyticsSections, snippetIds, type AnalyticsAttribution, type AnalyticsEvents, type Category, type CopyOutcome,
  type CopyType, type Placement } from './analytics-events';

const container = 'GTM-KSP6B8XZ';
const measurementId = 'G-8P9KBTDGF7';
const disableMeasurement = `ga-disable-${measurementId}` as const;
const canonicalOrigin = 'https://estragon.papercraft.games';
const storageKey = 'estragon.analytics.v1';
const denied = {
  analytics_storage: 'denied', ad_storage: 'denied',
  ad_user_data: 'denied', ad_personalization: 'denied',
};
const campaignValues = {
  utm_source: ['github', 'papercraft', 'godot', 'newsletter', 'community'],
  utm_medium: ['referral', 'email', 'social', 'organic'],
  utm_campaign: ['estragon', 'beta', 'showcase'],
} as const;
const campaignKeys = {
  utm_source: 'campaign_source', utm_medium: 'campaign_medium', utm_campaign: 'campaign_name',
} as const;
const externalOrigins = [
  'https://github.com', 'https://papercraft.games', 'https://godotengine.org',
  'https://www.npmjs.com', 'https://www.google.com', 'https://www.bing.com',
  'https://duckduckgo.com', 'https://www.reddit.com', 'https://news.ycombinator.com',
];
const anchorIds = ['start', 'demo', 'run', 'play', 'run-this-scene', 'full-source', 'main'];
const placements: Placement[] = ['header', 'footer', 'home', 'side', 'toc', 'prev_next', 'body'];
const scrollMilestones = [25, 50, 75, 90, 100] as const;

type Choice = 'granted' | 'denied';
type EventName = keyof AnalyticsEvents;
let active = false;
let initialized = false;
let context: Record<string, string>;
let page: AnalyticsAttribution;
let dataLayer: unknown[];
let routes: Set<string>;
let cleanUp: (() => void) | undefined;

export function analyticsEnabled() {
  return active;
}

export function track<K extends EventName>(event: K, parameters: AnalyticsEvents[K]) {
  if (!active) return;
  // Event parameters have command scope. No shared keys to clear between actions.
  pushCommand('event', event, { ...context, ...page, ...parameters, send_to: measurementId });
}

function pushCommand(...values: unknown[]) {
  // Google expects an arguments object for consent, js and set commands.
  function gtag() { dataLayer.push(arguments); }
  Reflect.apply(gtag, undefined, values);
}

function readChoice(): Choice | undefined {
  try {
    const choice = localStorage.getItem(storageKey);
    return choice === 'granted' || choice === 'denied' ? choice : undefined;
  } catch {
    return undefined;
  }
}

function storeChoice(choice: Choice) {
  try {
    localStorage.setItem(storageKey, choice);
    return true;
  } catch {
    if (choice === 'denied') {
      try { localStorage.removeItem(storageKey); } catch { /* Storage is unavailable. */ }
    }
    return false;
  }
}

function forgetCookies() {
  try {
    for (const part of document.cookie.split(';')) {
      const key = part.trim().split('=')[0];
      if (/^estragon_ga(?:_[A-Z0-9]+)?$/i.test(key)) {
        document.cookie = `${key}=; Max-Age=0; Path=/; Secure; SameSite=Lax`;
        document.cookie = `${key}=; Max-Age=0; Path=/; Domain=${location.hostname}; Secure; SameSite=Lax`;
      }
    }
  } catch { /* Storage can be blocked by browser settings. */ }
}

function privacySignal() {
  return (navigator as Navigator & { globalPrivacyControl?: boolean }).globalPrivacyControl === true ||
    navigator.doNotTrack === '1';
}

function attribution(): AnalyticsAttribution {
  const page_location = canonicalOrigin + context.canonical_path;
  let page_referrer = '';
  try {
    const referrer = new URL(document.referrer);
    if (externalOrigins.includes(referrer.origin)) page_referrer = referrer.origin + '/';
  } catch { /* Direct entry */ }
  const result: AnalyticsAttribution = { page_location, page_referrer };
  const search = new URLSearchParams(location.search);
  for (const key of Object.keys(campaignValues) as (keyof typeof campaignValues)[]) {
    const value = search.get(key);
    const allowed: readonly string[] = campaignValues[key];
    if (value && allowed.includes(value)) result[campaignKeys[key]] = value;
  }
  return result;
}

function destination(link: HTMLAnchorElement) {
  const url = new URL(link.href);
  if (url.origin === canonicalOrigin && routes.has(url.pathname)) {
    const anchor = url.pathname === context.canonical_path && url.hash;
    if (anchor === '#main') return;
    return {
      destination_category: (anchor ? 'anchor' : 'internal') as Category,
      destination_route: url.pathname + (anchor && anchorIds.includes(anchor.slice(1)) ? anchor : ''),
    };
  }
  if (url.protocol !== 'https:') return;
  let category: Category | undefined;
  if (url.hostname === 'github.com' && /^\/papercraftgames\/(Estragon|estragon-demos)(?:\/|$)/i.test(url.pathname)) {
    if (url.pathname.endsWith('.tscn')) category = 'scene';
    else if (url.pathname.includes('/packages/estragon/')) category = 'package_docs';
    else if (/\/(blob|tree|commit)\//.test(url.pathname)) category = 'source';
    else category = 'repository';
  } else if (url.hostname === 'www.npmjs.com' && url.pathname.startsWith('/package/@papercraftgames/estragon')) category = 'npm';
  else if (url.hostname === 'godotengine.org' || url.hostname === 'docs.godotengine.org' ||
    url.hostname === 'github.com' && url.pathname.startsWith('/godotengine/godot/')) category = 'godot';
  else if (url.hostname === 'papercraft.games') category = 'publisher';
  if (category) return { destination_category: category };
}

function collectEngagement() {
  const abort = new AbortController();
  const options = { signal: abort.signal };
  const linkClick = (event: MouseEvent) => {
    if (!(event.button === 0 && event.type === 'click' || event.button === 1 && event.type === 'auxclick')) return;
    if (event.defaultPrevented || !(event.target instanceof Element)) return;
    const link = event.target.closest('a[href]');
    if (!(link instanceof HTMLAnchorElement)) return;
    const target = destination(link);
    if (!target) return;
    const region = link.closest<HTMLElement>('[data-analytics-placement]')?.dataset.analyticsPlacement;
    const placement = placements.find(value => value === region) ?? 'body';
    const parameters = { ...target, placement };
    if (link.hasAttribute('data-analytics-start')) track('get_started_click', parameters);
    else if (link.hasAttribute('data-analytics-run')) track('local_run_click', parameters);
    else if (target.destination_category === 'npm') track('install_intent', parameters);
    else if (link.hasAttribute('data-analytics-demo-source')) track('demo_source_click', parameters);
    else if (['repository', 'source', 'scene', 'package_docs'].includes(target.destination_category)) track('source_link_click', parameters);
    else if (parameters.destination_route && /\/(docs|api|examples)\//.test(parameters.destination_route)) track('doc_navigation', parameters);
    else track('navigation_click', parameters);
  };
  document.addEventListener('click', linkClick, options);
  document.addEventListener('auxclick', linkClick, options);
  const expanded = new Set<string>();
  document.addEventListener('toggle', event => {
    if (!(event.target instanceof HTMLDetailsElement) || !event.target.open) return;
    const id = snippetIds.find(value => value === (event.target as HTMLDetailsElement).dataset.analyticsSnippet);
    if (!id || expanded.has(id)) return;
    expanded.add(id);
    track('snippet_expand', { snippet_id: id });
  }, { ...options, capture: true });

  const scrollDepth = () => {
    const height = document.documentElement.scrollHeight - innerHeight;
    if (height < 32 || scrollY <= 0) return 0;
    return scrollY >= height - 1 ? 100 : 100 * scrollY / height;
  };
  let scrollFrame = 0;
  const startingDepth = scrollDepth();
  const depths = new Set<number>(scrollMilestones.filter(percent => percent <= startingDepth));
  window.addEventListener('scroll', () => {
    if (scrollFrame) return;
    scrollFrame = requestAnimationFrame(() => {
      scrollFrame = 0;
      if (document.hidden) return;
      const depth = scrollDepth();
      for (const percent of scrollMilestones) {
        if (depth >= percent && !depths.has(percent)) {
          depths.add(percent);
          track('scroll_depth', { percent });
        }
      }
    });
  }, { ...options, passive: true });

  const waiting = new Map<Element, number>();
  const viewed = new Set<string>();
  if (typeof IntersectionObserver !== 'function') return () => {
    abort.abort();
    cancelAnimationFrame(scrollFrame);
  };
  const observer = new IntersectionObserver(entries => {
    for (const entry of entries) {
      window.clearTimeout(waiting.get(entry.target));
      waiting.delete(entry.target);
      if (!entry.isIntersecting || entry.intersectionRatio < .5 || document.hidden) continue;
      const element = entry.target as HTMLElement;
      waiting.set(element, window.setTimeout(() => {
        waiting.delete(element);
        if (document.hidden || !element.getClientRects().length) return;
        const id = analyticsSections.find(value => value === element.dataset.analyticsSection);
        if (id && !viewed.has(id)) {
          track('section_view', { section_id: id });
          viewed.add(id);
        }
        if (element.hasAttribute('data-analytics-run-view')) {
          const recipe = element.dataset.runRecipe === 'go-do' ? 'go_do' : 'checkout';
          if (!viewed.has(recipe)) track('run_instructions_view', { recipe });
          viewed.add(recipe);
        }
        observer.unobserve(element);
      }, 700));
    }
  }, { threshold: .5 });
  document.querySelectorAll('[data-analytics-section], [data-analytics-run-view]').forEach(element => observer.observe(element));
  const cancelDwell = () => {
    waiting.forEach(timer => window.clearTimeout(timer));
    waiting.clear();
  };
  document.addEventListener('visibilitychange', () => { if (document.hidden) cancelDwell(); }, options);
  return () => {
    abort.abort();
    observer.disconnect();
    cancelDwell();
    cancelAnimationFrame(scrollFrame);
  };
}

export function trackCopy(type: CopyType, outcome: CopyOutcome) {
  if (type === 'run') track('run_command_copy', {
    copy_type: type, copy_outcome: outcome,
    recipe: context?.content_slug === 'go-do' ? 'go_do' : 'checkout',
    recipe_os: 'macos_linux',
  });
  else track('source_copy', { copy_type: type, copy_outcome: outcome });
}

export function initAnalytics(panel: HTMLElement) {
  if (initialized || panel.dataset.enabled !== 'true' || import.meta.env.DEV || location.origin !== canonicalOrigin ||
    window.top !== window || panel.dataset.canonicalPath !== location.pathname) return;
  routes = new Set(panel.dataset.routes?.split(' '));
  if (!routes.has(location.pathname)) return;
  initialized = true;
  const slug = panel.dataset.contentSlug!;
  const pageType = panel.dataset.pageType!;
  context = { canonical_path: location.pathname, content_slug: slug, page_type: pageType };
  if (pageType === 'examples' && slug !== 'index') context.example_slug = slug;
  if (pageType === 'demos' && slug !== 'index') {
    context.demo_slug = slug;
    context.platform = slug === 'counter' ? 'browser_desktop' : 'desktop';
  }

  const analyticsWindow = window as Window & {
    dataLayer?: unknown[];
    estragonAnalytics?: Readonly<AnalyticsAttribution & Record<string, string | boolean>>;
    [disableMeasurement]?: boolean;
  };
  dataLayer = analyticsWindow.dataLayer ??= [];
  analyticsWindow[disableMeasurement] = true;
  pushCommand('consent', 'default', denied);
  const open = panel.querySelector<HTMLButtonElement>('[data-privacy-open]')!;
  const settings = panel.querySelector<HTMLDialogElement>('dialog')!;
  const allow = settings.querySelector<HTMLButtonElement>('[data-privacy-allow]')!;
  const decline = settings.querySelector<HTMLButtonElement>('[data-privacy-decline]')!;
  const status = settings.querySelector<HTMLElement>('[data-privacy-status]')!;
  const respectSignal = privacySignal();

  const start = () => {
    if (active || privacySignal()) return;
    page = attribution();
    // The destination's Initialization trigger can run before queued commands.
    // Its Configuration settings can read the same values directly.
    const initialization = Object.freeze({
      ...context, ...page,
      allow_google_signals: false, allow_ad_personalization_signals: false,
      cookie_prefix: 'estragon', cookie_domain: location.hostname, cookie_path: '/',
    });
    analyticsWindow.estragonAnalytics = initialization;
    analyticsWindow[disableMeasurement] = false;
    active = true;
    pushCommand('consent', 'update', { ...denied, analytics_storage: 'granted' });
    pushCommand('js', new Date());
    pushCommand('set', { ...initialization });
    dataLayer.push(context, { 'gtm.start': Date.now(), event: 'gtm.js' });
    // The optimized destination emits its initial page view. No page_view or config command here.
    cleanUp = collectEngagement();
    const script = document.createElement('script');
    script.async = true;
    script.referrerPolicy = 'no-referrer';
    script.src = `https://www.googletagmanager.com/gtm.js?id=${container}`;
    document.head.append(script);
  };

  const refreshStatus = () => {
    status.textContent = respectSignal ? 'Analytics is off because of your browser privacy setting.' :
      active ? 'Analytics is on.' : 'Analytics is off.';
  };
  const stop = () => {
    // Disable the destination before consent updates and unload can flush hits.
    analyticsWindow[disableMeasurement] = true;
    const wasActive = active;
    active = false;
    delete analyticsWindow.estragonAnalytics;
    cleanUp?.();
    cleanUp = undefined;
    const remembered = storeChoice('denied');
    forgetCookies();
    if (wasActive) {
      pushCommand('consent', 'update', denied);
      // Unload the adopted container and its listeners. With storage blocked, a fresh page is denied by default.
      location.reload();
    } else if (!remembered) refreshStatus();
  };

  allow.disabled = respectSignal;
  open.hidden = false;
  open.addEventListener('click', () => {
    refreshStatus();
    if (!settings.open) settings.show();
    (respectSignal ? decline : allow).focus();
  });
  allow.addEventListener('click', () => {
    if (privacySignal()) return;
    storeChoice('granted');
    start();
    settings.close();
  });
  decline.addEventListener('click', () => {
    stop();
    settings.close();
  });
  settings.addEventListener('keydown', event => {
    if (event.key === 'Escape') settings.close();
  });
  settings.addEventListener('close', () => {
    if (settings.contains(document.activeElement) || document.activeElement === document.body) open.focus({ preventScroll: true });
  });
  window.addEventListener('storage', event => {
    if ((event.key === storageKey || event.key === null) && readChoice() !== 'granted' && active) stop();
  });
  window.addEventListener('pageshow', event => {
    if (event.persisted && active && (readChoice() !== 'granted' || privacySignal())) stop();
  });
  if (!respectSignal && readChoice() === 'granted') start();
  else {
    forgetCookies();
    if (!readChoice() && !respectSignal) {
      refreshStatus();
      // The site remains navigable while the visitor decides.
      settings.setAttribute('open', '');
    }
  }
}
