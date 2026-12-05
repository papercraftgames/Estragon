# WEB-04A run instructions review

[Issue #278](https://github.com/papercraftgames/Estragon/issues/278) follows the
owner's report that launching Go Do from Downloads installed in the wrong
directory and invoked an undefined Godot executable.

## Coverage

- Go Do uses the first shell block of the
  [merged source README](https://github.com/papercraftgames/estragon-demos/blob/54059d3ce99d9f69d832c318c8b29fe2a9a90594/go-do/README.md#run-from-source).
  The offline copy is checked against its SHA-256
  `91dac5f0e079c933372a07a22f1531b0ad726d7aa93ca3f7eb30cf1f2c4e6970`.
  This tracks the documentation separately from the pinned application and
  screenshot at `640ed698ab14b1c2ca6c2f023dfc9c3407db8445`.
- Counter links directly to its native recipe. The separate browser stage
  and its exported files were left intact.
- The homepage install is scoped to an existing Godot project with a
  package manifest. It refuses to run on top of the bundled addon. Get Started
  links to this guarded block for package use and to the Counter recipe for a
  full repository checkout. The original source snippets and manifest are
  preserved.

The shared recipe uses the exact scene and generated Script pair in each
existing tutorial. All pairs exist at the reviewed checkout
`a9ec4e8d2c76de81eae5eba68648d94f250e31d4`.

| Tutorial | Scene |
| --- | --- |
| Counter | `examples/counter/Counter.tscn` |
| Native composition | `examples/ggx/TwoD.tscn` |
| Keyed components | `examples/core_reactivity/Named.tscn` |
| Value controls | `examples/values/Values.tscn` |
| Typed data | `examples/data/Gallery.tscn` |
| Layout presets | `examples/layouts/Layouts.tscn` |
| Responsive grid | `examples/responsive/ResponsiveGallery.tscn` |
| Text and scroll | `examples/text/TextLayout.tscn` |
| Spatial adapters | `examples/ggx/ThreeD.tscn` |

## Verification

- Viewed the emitted HTML and extracted its command text, including all nine
  tutorial blocks, Go Do and the homepage. Every block passed `bash -n` and
  `zsh -n`. The
  Go Do block matched the public recipe byte for byte when restored to its
  Markdown line ending. Each tutorial was checked with `git cat-file -e` for its
  scene and generated Script at the pinned commit. The deployed
  `/docs/source-manifest.json` matched the new build byte for byte.
- Executed the emitted Go Do and Counter blocks with `bash` from two unrelated
  disposable directories, with no `GODOT_BIN`. Used Linux x86-64 Godot
  `4.7.stable.official.5b4e0cb0f`, isolated XDG data and software-rendered Xvfb.
  Go Do cloned, installed with frozen Yarn, printed `GO_DO_BUILD_OK`
  and opened the Godot editor. Counter cloned, imported the checkout and
  rendered its scene at Count: 0. The starting directories received no
  dependencies or lockfiles.
- Stubbed guards verified that occupied clone paths, failed clones, missing
  scene/project files and failed Counter imports stop the sequence. The
  homepage did not issue a Yarn install in an unrelated folder or a checkout
  with the bundled addon. The public README PR checked failed Go Do install
  and compile before launch.
- The owner's report covers the standard Mac path and Go Do install, compile
  and editor launch. This review executed Godot on Linux only. Windows,
  Godot 4.0.4 and manual Run Project were untested in this run. Existing
  tutorial proof is unchanged, including the responsive gallery's recorded
  4.0.4 limitation.
- `bun install --frozen-lockfile` and `bun run check` passed. In `website/`,
  frozen Yarn 1.22.22 install, `run check`, `run build` and `run check:dist`
  passed with Node.js 22.23.5.

[Browser smoke](browser-smoke.ts) was run in Chrome 158 against
`http://127.0.0.1:4326`. It checks clipboard bytes for the complete recipes
at 320 and 1440 pixels, keyboard activation, the clipboard selection fallback
and the Counter and package install links. It takes the preview or deployed
URL as its first argument and runs beside an external Playwright install.
The previous [showcase smoke](../web04/browser-smoke.ts) also passed for
browser Counter launch, input, reset, fullscreen and fallback.

After owner merge, verify the Pages build and run the browser smoke against
`https://estragon.papercraft.games` before marking the follow-up complete.
