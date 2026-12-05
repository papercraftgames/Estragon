# WEB-06 verification

The [analytics guide](../../docs/analytics.md) defines the event mapping and
owner activation steps. This review checks local website behavior. The
canonical stream and actual GA4 event receipt still need owner verification.

## Reproduce

In `website/`, using Node 22.23.5:

```sh
corepack yarn@1.22.22 install --frozen-lockfile --non-interactive
corepack yarn@1.22.22 run check
export PUBLIC_ESTRAGON_ANALYTICS_READY=true
corepack yarn@1.22.22 run build
corepack yarn@1.22.22 run check:dist
corepack yarn@1.22.22 run preview --host 127.0.0.1 --port 4330
```

Run the [browser smoke](browser-smoke.ts) alongside an isolated install of
Playwright and `@axe-core/playwright`, with Chrome available. Provide the URL
and an existing capture directory:

```sh
node --experimental-strip-types browser-smoke.ts http://127.0.0.1:4330 /absolute/path/to/captures
```

The smoke serves local build files under an intercepted canonical origin. It
fulfills the Google Tag Manager request with a mock and aborts unrecognized
external requests. It also checks the flagged output at its real localhost
origin, where there is no collection.

The Counter uses its actual published Web export for launch, input, Escape,
and fullscreen. Controlled iframe responses cover load failure and timeout.
The runner inspects data layer objects and asserts representative parameters.
It injects extraneous URL queries and iframe message fields to test the
sanitization boundary.

## Review captures

- [Desktop settings](privacy-desktop.webp)
- [Mobile consent](privacy-mobile.webp)

The files show the existing Threshold site with the consent UI enabled in
the mock browser. They do not show account-side analytics or live collection.

## Direct delivery continuation

The mocked test now checks the Google event argument objects, including
`send_to`, and confirms the app queues neither a second config nor an
explicit page view. It tests that a later external link or early player
close has no stale destination path or duration.

The [real-tag smoke](real-tag-smoke.ts) runs the actual published GTM script
against the local flagged build through an intercepted canonical origin.
All external requests are fulfilled or blocked. Collection requests are
inspected locally and are never forwarded. Download the current public
script separately, then use the same preview.

```sh
curl --fail --silent --show-error 'https://www.googletagmanager.com/gtm.js?id=GTM-KSP6B8XZ' -o /tmp/estragon-public-tag.js
node --experimental-strip-types real-tag-smoke.ts http://127.0.0.1:4330 /tmp/estragon-public-tag.js
```

Append `--require-privacy` after the reviewed destination configuration is
available. That mode requires safe automatic page-view context and isolated
cookies in addition to direct custom delivery. The observed public script
at review had SHA-256
`711dd50e16f22557da3fcd22dd240214c8cd34d841ef02005c37d35897daa450`.
It emitted one automatic page view plus sanitized `section_view` and
`source_copy` requests with the expected destination, section ID and copy
outcome. It also put a synthetic
raw query and referrer into the automatic page view and created
parent-domain `_ga` cookies. Withdrawal removed the Estragon-scoped cookie.
The privacy acceptance mode therefore remains blocked on the existing
destination tag configuration. This proves browser request construction.
Tag Assistant and actual GA4 receipt still need owner verification after
the reviewed configuration and site deploy.

## Initialization and cookie scope continuation

The merged Pages deployment had analytics enabled when checked. The public
container still failed the strict initialization check. In isolated Chrome,
we tested the published `/gtag/js?id=G-8P9KBTDGF7` and
`/gtag/js?id=GTM-KSP6B8XZ` scripts with one `config` command containing
the scoped cookie settings, sanitized location/referrer and
`send_page_view: false`. Both emitted the raw automatic page view before
honoring the queued settings. One explicit `page_view` then produced a
second, sanitized page view. Both created parent-domain GA cookies. The
site keeps the unified `/gtm.js` loader and adds no explicit page view.

We also tested a local copy of the same published `/gtm.js` script with only
its existing destination's initialization configuration populated. The
test fixture used the known synthetic homepage inputs and the cookie,
privacy and reporting values in the guide. It supplied literal values in
the destination resource's configuration table. It does not verify GTM
variable resolution in the owner's published container. The vendor
runtime code and triggers were unchanged. The strict smoke passed: one sanitized automatic
page view, direct custom events to the same destination, isolated cookie
names/domain, and no collection during the tested withdrawal. Seeded
parent-site cookies survived unchanged. The site's measurement opt-out
flag is set before its withdrawal consent update and reload. The fixture
was never served to visitors or sent to Google. The live destination has
not received that configuration.

Rerun the same smoke with `--require-privacy` against bytes from the
reviewed destination after the owner applies the configuration. Pause the
deployed site via the existing flag until the initial page view and cookie
checks pass.
