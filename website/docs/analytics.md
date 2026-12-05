# Estragon website analytics

WEB-06 ([#280](https://github.com/papercraftgames/Estragon/issues/280)) uses the
existing unified Tag Manager container `GTM-KSP6B8XZ` and the owner-confirmed
Estragon GA4 stream `G-8P9KBTDGF7`. The owner enabled
`ESTRAGON_ANALYTICS_READY` and disabled enhanced measurement in the stream.
The Pages build still reads that activation variable. The code requires the
canonical HTTPS origin, a published editorial route, the top-level document
and an explicit analytics grant or remembered grant.

The site queues one `gtag('event', name, parameters)` command per action.
Each command targets `G-8P9KBTDGF7` with `send_to`. Parameters belong to that
event and optional keys are omitted. The existing optimized destination on
**Initialization – All Pages** produces the automatic page view. The site
sends no additional page-view command or configuration command and loads
one script. Custom delivery needs no GTM custom triggers, GA4 Event tags or
per-event variables.

## Remaining account-side privacy settings

**Review before deploying with analytics enabled.** An isolated Chrome
test using the actual published container intercepted a single automatic
page view and separate direct custom event requests. The custom event
carried the confirmed destination and sanitized values. The automatic page
view used the unsanitized query/referrer and created parent-domain
`_ga` cookies even though the page queued sanitized settings. The queued
settings apply to later events in that runtime. The existing destination's
Initialization trigger must receive its settings when it fires. Adding a
second config command is unnecessary for event delivery and does not fix
the already-observed initialization. If the existing destination cannot
be edited and verified, pause collection with the existing repository
variable and redeploy. No account settings were changed in this PR.

1. In the existing **Google Analytics destination tag** in GTM, use
   **Configuration settings** on the current tag. Keep its Initialization
   trigger and one automatic page view. Leave enhanced measurement off.
2. For `page_location` and `page_referrer`, create GTM **JavaScript Variable**
   variables with Global Variable Name `estragonAnalytics.page_location`
   and `estragonAnalytics.page_referrer`, and set the respective configuration
   fields to those variables. The consented page sets this frozen,
   sanitized object synchronously before inserting the loader. Map
   `campaign_source`, `campaign_medium` and `campaign_name` the same
   way when present. Use the object for shared page-view context fields
   `canonical_path`, `page_type`, `content_slug` and optional
   `example_slug`, `demo_slug`, `platform`. Keep those fields in the
   destination's **Shared event settings**, or in its initialization
   configuration if that is where Preview shows them on the initial hit.
   Avoid built-in Page URL, Referrer and Click URL variables.
3. Set `cookie_prefix=estragon`, `cookie_domain=estragon.papercraft.games`,
   `cookie_path=/`, and boolean false for `allow_google_signals` and
   `allow_ad_personalization_signals`. Keep Ads destinations, cross-domain
   linking and user-provided data disabled. Review email and query redaction
   as defense in depth, and keep the authorization and retention appropriate
   to the project. Test internal/developer filters before activating them.
   The site deliberately leaves legacy parent-domain cookies alone.
4. In Tag Assistant, verify consent and the initial request with controlled
   URL query and referrer values. Check for one page view, canonical URL
   and bounded context, the prefix and domain of the actual GA cookies,
   and absence of any hit before grant or after withdrawal. The
   [intercepted real-tag smoke](../evidence/web06/README.md) has a
   `--require-privacy` acceptance mode for the reviewed tag. After review
   and owner-controlled publication, leave the existing site flag on or
   re-enable it if paused. Confirm representative events and parameters in
   Hits Sent and the Estragon GA4 property's Realtime/DebugView after
   deploying. The browser proof intercepts requests locally and does not
   establish receipt.

[Unified tag release notes](https://support.google.com/tagmanager/answer/4620708?hl=en) ·
[GA4 destination configuration](https://support.google.com/tagmanager/answer/9442095?hl=en) ·
[Initialization trigger behavior](https://support.google.com/analytics/answer/18411054) ·
[Google event command](https://developers.google.com/tag-platform/gtagjs/reference#event) ·
[Consent checks](https://developers.google.com/tag-platform/security/guides/consent-debugging) ·
[Data redaction](https://support.google.com/analytics/answer/13544947)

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
forwarded by the repository. The automatic destination can independently
read document URLs. Its initialization settings and redaction must be
checked against actual requests before further collection. The HTTP referrer
policy limits outgoing referrer headers to origins, and the loader requests
no referrer.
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

| Analytics event | Parameters and trigger |
| --- | --- |
| `page_view` (automatic) | Existing optimized destination, once per eligible document after grant. The iframe has no tag and the site sends no explicit page view. Verify canonical location, referrer, campaign and page context at initialization. |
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
are passed as the third argument of the Google event command in the single
data layer.

```json
{
  "send_to": "G-8P9KBTDGF7",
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

This is the parameter object for `gtag('event', 'run_command_copy', parameters)`.
The configured stream may also record its ordinary `session_start`, `first_visit`
and `user_engagement`. Enhanced scroll, link, download, search, form and
history-page measurements stay off.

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
