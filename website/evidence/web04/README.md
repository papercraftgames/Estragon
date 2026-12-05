# WEB-04 showcase review

[Issue #271](https://github.com/papercraftgames/Estragon/issues/271) coordinates
the [merged Go Do source PR](https://github.com/papercraftgames/estragon-demos/pull/1)
and the Threshold website integration. The website uses the shared logo,
LondonTwo display type, black-and-white rules, header and footer. The existing
Threshold poster and example layouts stay in place.

## Composition comparison

1. **Full-width feature.** A short catalogue introduction leads into a Go Do
   headline and actions above a large, uninterrupted workspace image. Counter
   follows as a compact split row.
2. **Split feature.** The Go Do text and actions sit to the left of the capture
   on desktop. This brings the Counter closer to the top, at the cost of native
   text size and room to read the task details.

The first composition gives Go Do's three-pane app the same prominence as the
rest of the editorial page. The second works for the Counter because its
single panel remains legible in a smaller image. The homepage uses the split
treatment as an entry point. Go Do's detail page offers the capture at full
resolution and a direct link to local run instructions.

| View | Desktop | Mobile |
| --- | --- | --- |
| Homepage | [1440 px](home-1440.webp) | [390 px](home-390.webp) |
| Selected catalogue | [1440 px](catalogue-1440.webp) | [390 px](catalogue-390.webp) |
| Split catalogue experiment | [1440 px](layout-split-1440.webp) | |
| Go Do detail | [1440 px](go-do-1440.webp) | [390 px](go-do-390.webp) |
| Counter before launch | [1440 px](counter-1440.webp) | [390 px](counter-390.webp) |
| Counter after increment | [1440 px](counter-playing-1440.webp) | [390 px](counter-playing-390.webp) |
| Counter with a failed asset request | | [390 px](counter-fallback-390.webp) |

The alternate composition is a stylesheet override applied to the real
catalogue during the browser check. Only the selected layout ships.

## Source and runtime evidence

- Go Do source is pinned to public revision
  `640ed698ab14b1c2ca6c2f023dfc9c3407db8445`. The 2400 × 1560 PNG is the
  unmodified capture from that revision. It shows the actual Godot 4.7 native
  scene using a fictional workspace and the published Estragon dependency
  pinned in [Go Do's project manifest](https://github.com/papercraftgames/estragon-demos/blob/640ed698ab14b1c2ca6c2f023dfc9c3407db8445/go-do/package.json).
  [Capture and reproduction instructions](https://github.com/papercraftgames/estragon-demos/blob/640ed698ab14b1c2ca6c2f023dfc9c3407db8445/go-do/README.md#reproduce-the-screenshot)
- The Counter preview uses the existing archived native capture. The playable
  scene is the freshly recompiled public Counter from Estragon
  `ab6b1c337441af80aa402b6023c35155dcaee7c1`. The export used Linux x86-64 Godot
  `4.7.stable.official.5b4e0cb0f`, its official single-thread Web release
  template, and the documented temporary project. The final asset checksums and
  licenses are recorded with the [build recipe](../../demo-export/README.md).
- The focused browser build uses WebGL 2. It keeps only the current count in
  the running scene. The Go Do workflow depends on access to a desktop folder
  and stays native. The in-canvas UI presents Godot's native controls with a
  keyboard escape and an HTML run/walkthrough fallback outside the canvas.

## Local verification

From `website/`, use Node 22.23.5 with Corepack and run:

```sh
corepack yarn@1.22.22 install --frozen-lockfile --non-interactive
corepack yarn@1.22.22 run check
corepack yarn@1.22.22 run build
corepack yarn@1.22.22 run check:dist
corepack yarn@1.22.22 run preview --host 127.0.0.1 --port 4324
```

[Browser smoke](browser-smoke.ts) runs beside the reviewer's external
Playwright and `@axe-core/playwright` install, with the preview URL and a new
capture directory as its arguments:

```sh
node --experimental-strip-types browser-smoke.ts http://127.0.0.1:4324 /absolute/path/captures
```

The frozen install, Astro check and build, and static artifact check passed.
Chrome 158 rendered the site at 1440 and 390 pixels with reduced motion enabled.
The tested pages reported no axe WCAG A/AA violations. The 320-pixel home
navigation was also traversed by keyboard. The smoke verified that the player
stays unloaded before launch, accepts keyboard and pointer input, shows the
changed count, resets, enters and exits fullscreen, and returns focus to
Launch after Escape. A blocked WASM request and disabled JavaScript both
retained the native walkthrough. Physical phones, other browser engines and
manual interactive Godot sessions were outside this verification.

## After owner merge

Confirm the Pages workflow, then run the browser smoke against
`https://estragon.papercraft.games`. The actual nested loader, PCK and WASM
responses must be successful, and the WASM response must serve
`application/wasm`. Verify the public Go Do links and image revision and record
the deployed check in #271.
