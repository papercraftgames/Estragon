# Estragon website analytics

WEB-06 ([#280](https://github.com/papercraftgames/Estragon/issues/280)) uses
basic consent and the owner-supplied GTM container `GTM-KSP6B8XZ`. A read-only
request for the public container showed one GA4 destination, `G-8P9KBTDGF7`,
and enabled enhanced measurement rules. Verify that measurement ID in the
Estragon account before activation. Property ownership, the reviewed GTM
mapping, and receipt in GA4 are pending account access and owner review.

The website keeps analytics disabled until the GitHub Actions repository
variable `ESTRAGON_ANALYTICS_READY` is exactly `true`. The existing Pages build
reads it as `PUBLIC_ESTRAGON_ANALYTICS_READY`. Enable it only after reviewing
the settings below. The website always requires the exact
`https://estragon.papercraft.games` origin, the editorial route and the
top-level document. Use the isolated browser proof for preview. No GA
destination ID belongs in the site code.

## Owner setup and activation

1. In GA4 **Admin → Data streams**, open the Estragon web stream. Confirm
   the domain, property, and measurement ID against the destination above.
   In GTM, open that exact container and inspect its current published
   version and destinations. Keep the parent site's property and container
   out of this workspace.
2. In the Estragon stream, turn off enhanced measurement. In particular,
   disable history-driven page views, scroll, outbound clicks, file
   downloads, site search, forms and video. The repo supplies page views,
   contextual clicks and depth. There is no download, search or form
   measurement. GA's ordinary `session_start`, `first_visit` and
   `user_engagement` may remain available with consent.
3. Configure one **Google tag** for the verified destination. Fire it at
   Container Loaded on the canonical HTTPS hostname only, with
   `analytics_storage` required. The page pushes default denied and the
   analytics-only grant before loading GTM. Do not add a template that
   replaces that grant or another Google tag or noscript installation.
   Set `send_page_view` to boolean false, `cookie_prefix` to `estragon`,
   `cookie_domain` to `estragon.papercraft.games` and `cookie_path` to `/`.
   Set `allow_google_signals` and `allow_ad_personalization_signals` to
   boolean false. Review the configuration and cookie names in Preview.
4. Create Data Layer Variables for the common context and relevant event
   parameters below. Map `page_location` and `page_referrer` from the
   sanitized data layer in the Google tag configuration and shared event
   settings. Map `campaign_source`, `campaign_medium` and `campaign_name`
   in the Google tag configuration using the corresponding Data Layer
   Variables. Where a URL/referrer is needed use these fields, not GTM's
   built-in Page URL, Referrer or Click URL variables. Review automatic
   requests for actual values, including page view and engagement.
5. Use an exact Custom Event trigger for `estragon_page_view` and one GA4
   Event tag named `page_view` for that trigger. For other events use anchored
   Custom Event trigger patterns drawn from the event dictionary and GA4
   Event tags with the built-in **Event** variable as event name. Group
   events with identical parameter sets and reuse common Google tag event
   settings. Keep `analytics_storage` and the canonical hostname on each
   trigger/tag setup. Map only the parameters for that event group
   so persistent Data Layer Variables from earlier actions do not appear on
   unrelated events. Omit absent optional parameters, especially
   `destination_route` on external links and `active_ms` on early close.
6. Keep Ads destinations, Signals, personalization and cross-domain linking
   disabled for this integration. Enable email redaction and review URL
   query redaction for known sensitive keys such as `email`, `token`,
   `search`, and `q`. Choose the shortest useful data retention. Define
   internal/developer traffic filters and test in **Testing** mode before
   making them active. Review the visitor disclosure and data access.
7. Preview a candidate in Tag Assistant with an owner-controlled test
   release of this site and an isolated browser profile. For a clean
   post-merge path, first deploy with the flag off, review/publish the
   container after Preview, then set the repository variable and run the
   existing website workflow on main. This only enables the consent UI and
   eligible loader. Verify denied, granted, declined and withdrawn states,
   and verify parameters and receipt in the Estragon property's DebugView
   and Realtime. Inspect collection requests with deliberately disallowed
   queries/referrers to ensure the configured tag never sends them. Confirm
   the correct destination and one page view per editorial navigation.
   If review fails, unset the variable and redeploy to disable the loader.

[Consent mode setup](https://developers.google.com/tag-platform/security/guides/consent) ·
[Tag Assistant consent checks](https://developers.google.com/tag-platform/security/guides/consent-debugging) ·
[GA4 page views](https://developers.google.com/analytics/devguides/collection/ga4/views) ·
[Enhanced measurement](https://support.google.com/analytics/answer/9216061) ·
[Data redaction](https://support.google.com/analytics/answer/13544947) ·
[Tag Manager data layer](https://developers.google.com/tag-platform/tag-manager/datalayer)

## Data and consent boundaries

The controls offer equal allow and decline choices and a persistent footer
setting. The choice lives in local storage. GPC and Do Not Track suppress
collection even with a saved grant. Before consent, the only GTM-shaped value
is the local default-denied command. On withdrawal, the site stops its own
collection and listeners, sends a consent update, expires the visible
site-prefixed GA cookies at path `/` and reloads to unload the container.
Other cookie prefixes stay alone. Withdrawal does not erase historical GA
records. The site never observes Go Do documents, user text or clipboard
contents. [Google data safeguards](https://support.google.com/analytics/answer/6004245)

The reported location comes from the site's published canonical route list.
The allowed external referrers are origins only. An unknown or same-site
referrer is omitted from acquisition rather than reported as an arbitrary
URL. Links report only curated internal routes and a few fixed anchors or
an external category. The site does not change the visitor's URL.
Campaign tags are exact, case-sensitive tokens:

- `utm_source`: `github`, `papercraft`, `godot`, `newsletter`, `community`
- `utm_medium`: `referral`, `email`, `social`, `organic`
- `utm_campaign`: `estragon`, `beta`, `showcase`

Other campaign values, click IDs, URL queries and fragments are not
forwarded by the repository. The configured Google tag can independently
read document URLs. The flag stays off until GTM/GA overrides and redaction
have been checked against actual requests. The HTTP referrer policy limits
outgoing referrer headers to origins, and the loader requests no referrer.
GA's built-in session and engagement signals remain subject to Google tag
configuration, consent, filtering and blockers.

## Event dictionary

All custom events are consent-gated. Common context is `page_type`
(`home`, `docs`, `api`, `examples`, `demos`), `content_slug` (published
slug, `index` or `home`), and `canonical_path` (published route).
Tutorials also provide `example_slug`. Demo details provide `demo_slug`
and `platform` (`desktop` or `browser_desktop`). Names and enumerations are
defined in [analytics-events.ts](../src/lib/analytics-events.ts). Use the
page-view context for example and demo visits.

| Data layer event | Parameters and trigger |
| --- | --- |
| `estragon_page_view` | Tag maps to GA4 `page_view`. One per eligible document after grant or remembered grant. Sanitized `page_location`, `page_referrer`, and allowed campaign fields. The raw Counter iframe has no tag. |
| `navigation_click`, `doc_navigation` | One delegated event per eligible link activation. The latter identifies docs, API or examples destinations unless the link has a more specific action. |
| `get_started_click`, `install_intent`, `source_link_click` | Get Started CTA, published npm link, or source/scene/repository/package guide link. They represent intent. |
| `demo_source_click`, `local_run_click` | Dedicated demo source link or native-run link, including the Counter stage and Go Do. Uses the same link parameters. |
| `scroll_depth` | Integer `percent` at 25, 50, 75, 90, 100. Once per threshold on a visible scrollable page. The depth at consent becomes the baseline. |
| `section_view` | `section_id` from the editorial registry, once per document after 700 ms at at least 50% visibility. Larger sections use the heading or lead row. A hidden document cancels pending views. |
| `run_instructions_view` | `recipe` is `go_do` or `checkout`. Same visibility and dwell requirement at the run heading. |
| `snippet_expand` | `snippet_id` is `counter_imports` or `full_source`. One opening per ID after consent. |
| `source_copy` | `copy_type` is `full_source` or `install`. `copy_outcome` is `success`, `selection_fallback` or `unavailable`. Success follows resolved clipboard write. |
| `run_command_copy` | Same outcomes, `copy_type=run`, `recipe=go_do\|checkout`, `recipe_os=macos_linux`. The OS field describes the shared recipe. |
| `demo_launch` | `attempt=initial\|retry`. One per consented launch. |
| `demo_ready`, `demo_error` | Integer `duration_ms` from launch to ready or terminal failure, capped at 3,600,000. `error_category=timeout\|load\|unsupported`. Unsupported is used only when a required browser API is detectably absent. |
| `demo_close` | `close_reason=button\|escape`. `active_ms` uses ready-to-close wall time and is omitted for early close. Failed attempts emit only the error, not close. |
| `demo_fullscreen` | Successful fullscreen transition while the current consented player remains active. |
| `demo_first_interaction` | First trusted primary pointer input or supported keyboard activation on the actual canvas after ready, once per run. It measures interaction with the canvas and does not infer increment or reset. |

Link parameters are `placement` (`header`, `footer`, `home`, `side`, `toc`,
`prev_next`, `body`), `destination_category` (`internal`, `anchor`,
`repository`, `source`, `scene`, `npm`, `package_docs`, `godot`,
`publisher`) and optional `destination_route` (curated internal targets).
No click text or full external URL is included. Context and measured values
are plain objects pushed to the single data layer.

```json
{
  "event": "run_command_copy",
  "canonical_path": "/examples/counter/",
  "content_slug": "counter",
  "page_type": "examples",
  "example_slug": "counter",
  "copy_type": "run",
  "copy_outcome": "success",
  "recipe": "checkout",
  "recipe_os": "macos_linux"
}
```

## Reports and limits

Register useful event-scoped dimensions such as `page_type`, `content_slug`,
`placement`, `destination_category`, `copy_type`, `copy_outcome`, `recipe`,
`demo_slug`, and `error_category`. Use `duration_ms` as an event-scoped
millisecond metric. Use built-in path, source/medium, campaign, device and
browser dimensions instead of registering duplicates.
[Custom dimensions and metrics](https://support.google.com/analytics/answer/14240153)

- Explore landing page and source/medium, then Get Started or docs/examples
  navigation and demo visits. Break down documentation path, engagement
  depth and run or source copy outcomes by topic.
- Filter source clicks and npm intent by placement and destination category.
  Break down Go Do source and local-run interest using `demo_slug=go-do`
  and `recipe=go_do`.
- Build a launch → ready → first interaction funnel for Counter. Break
  failures down by category and browser. Compare load durations only for
  events that report them.
- For adoption key events, create derived events such as
  `install_command_copied` from successful install `source_copy`, or
  `run_command_copied` from successful `run_command_copy`. Mark these and
  `demo_first_interaction` if useful. Keep page views and blanket clicks out.
  These actions do not establish a successful install or native run.

Reports describe visitors who consent and whose browsers permit collection.
GitHub, npm, desktop installs and native Go Do activity remain outside the
site's measurement. A data layer event or script load shows local wiring.
Confirm receipt and mapped parameters in the correct GA4 property before
calling the integration live.
