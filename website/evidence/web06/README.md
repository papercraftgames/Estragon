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
