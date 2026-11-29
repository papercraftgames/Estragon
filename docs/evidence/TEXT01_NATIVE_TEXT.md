# TEXT-01 #205 — native text layout and accessibility boundaries

Review-ready implementation; owner review/merge pending. Frozen implementation, fixtures and collector: `3d0617ccff7f26a47ce46b4ffae6a42596bad052`, base owner-merged CORE-03 PR #244/main `bac2813`. Later delivery commits contain evidence/documentation only. The live issue/sole PR records the final review SHA and independent required CI.

## Result and contract

[Text API/gallery and accessibility audit](../TEXT.md). Text and inherited Button/Toggle/Checkbox/Radio labels use Godot TextParagraph/TextServer for actual native shaping, fallback, bidi, breaking and drawing. A numeric intrinsic-width signal from the existing pure layout model delegates to its existing weak-host coordinator; the existing bounded allocated measurement pass supplies wrapped height. No new text shaper, layout solver, scheduler, CSS cascade, native Node wrapper or compatibility path.

Both approved Linux engines pass the complete focused feature collector: compiler13, native82, graphical form19, real editor20, fresh restart3, import/build and immutable package/map/UID audits. Native19 runs independently and inside repaired current/main Play and restart. TypeScript+30 policy tests and460 paired/unique script UIDs pass. Manual interactive smoke is UNTESTED; actual native input/renderer/editor proof is automated and separate.

## Exact reproduction

Linux only, self-contained editor settings/XDG, Xvfb/software Mesa, new absolute output directories. No checkout editor preferences are changed or plugin force-enabled. Native engine child PATH excludes external contributor tools. Only official4.0.4 and pinned4.7 are launched.

```sh
docker exec -w /repo -e COREPACK_ENABLE_PROJECT_SPEC=0 -e LIBGL_ALWAYS_SOFTWARE=1 -e LP_NUM_THREADS=2 estragon-e04-local \
  xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-text.ts --editor \
  --engine 4.0.4=/evidence/engine404/Godot_v4.0.4-stable_linux.x86_64 \
  --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 --output /evidence/issue205-review-ready

docker exec -w /repo -e COREPACK_ENABLE_PROJECT_SPEC=0 -e LIBGL_ALWAYS_SOFTWARE=1 -e LP_NUM_THREADS=2 estragon-e04-local \
  xvfb-run -a corepack yarn@1.22.22 node --experimental-strip-types tools/check-edges.ts \
  --engine 4.0.4=/evidence/engine404/Godot_v4.0.4-stable_linux.x86_64 \
  --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 --output /evidence/issue205-frozen-regressions

bun install --frozen-lockfile
bun run check
git diff --check origin/main...HEAD -- . ':!tests/text/evidence/**'
```

| Engine | Official binary SHA256 |
| --- | --- |
| 4.0.4.stable.official.fc0b241c9 | `e9a0db9798cf53385693898af39f98d0065552c0808b9e7eb82cfcb0da880ae9` |
| 4.7.stable.official.5b4e0cb0f | `f85bbc6b15e22416c7d797cd60b63286dd67b9cb13498847056c18520ae55a75` |

## Immutable installed proof

Each collector packs twice and verifies a reproducible direct-Yarn development tarball, then installs that single immutable artifact on both engines. Feature tar SHA256 `f5cceb30ffa524f76f391e253d4f44f4e63198d372c38c955839169ae42b93f0`; regression tar SHA256 `5eeb183ba44bb5c33a0dc797ebaee37de65833888f3cf686c5287b53a145e542`. Their archive digests differ, while all223 file hashes and frozen source heads are identical. Both retain105 addon UIDs and219 addon files. They verify unchanged installed bytes after native/editor use; source/generated map hashes and canonical generated UIDs are checked independently. No source version, release overlay, tag, registry or publication changes.

[Feature package manifest](../../tests/text/evidence/feature-package-manifest.json), [regression package manifest](../../tests/text/evidence/regression-package-manifest.json), [feature4.0.4](../../tests/text/evidence/feature/4.0.4/summary.json), [feature4.7](../../tests/text/evidence/feature/4.7/summary.json), [regression4.0.4](../../tests/text/evidence/regression/4.0.4/summary.json), [regression4.7](../../tests/text/evidence/regression/4.7/summary.json), [artifact hashes](../../tests/text/evidence/files-manifest.json). Original complete stdout, command arrays, timeouts/exits, engine/source/font provenance and raw diagnostics are retained beside the summaries. Exactly four expected editor build-callback rejections occur per initial editor run; restart has none. Native/frontend/graphics have no unexpected errors.4.0 optional isolated preflight/symlink introspection is BLOCKED; mandatory actual-path semantics and rollback pass.

## What was verified

- Compiler13: real native Script metadata/types for inherited wrap/direction/language/localization, Unicode source, deterministic code/maps and six authored type/unknown-property rejections.
- Native82: long/multiline/blank/trailing text; arbitrary/word/smart breaking; Unicode, combining marks, emoji and Arabic/Hebrew bidi; explicit FontVariation fallback with primary/system fallback disabled and deterministic copied DejaVu font; mutable Font invalidation,2× font-size and locale/literal boundaries; local color redraw without reshaping; finite zero/max width; Grid/Wrap/column/nested/row percentages, padding/border/scroll gutters and content height; empty indicator footprints; retained identities/idle counters; removal/reentry Font subscriptions and native pack/reload.
- Graphic19: real source-authored form geometry, input follows wrapped label; RTL/local color/scrolling; actual resize and retained native identities; Input→Checkbox→Button Tab, Enter activation, disabled exclusion and actual focus ring; unrelated rerender/idle;2× logical font and1.5× native Window content scaling; authored Gogo packing and native output/delegate reconstruction.
- Editor20/restart3: actual associated CodeEdit, highlighter and edit/undo/redo; nonempty actual compiled output/cache; invalid unsaved unknown and typed properties block both current/main Play and retain code/map/UID/timestamp/cached Script; repair saves latest Gogo and runs all19 real native game checks. Cold restart imports the authored native scene and repeats the game. Managed output is not persisted into the edited scene.

Existing paired regression includes geometry/edges/transactions, Grid/Wrap math, L12 parent budgets, allocated layout59, scroll placement44, UI05 values79/wheel3/geometry8, Radio65, Input52, Checkbox27 and Focus42, plus alignment and prior geometry suites. Expected native/transaction diagnostic families remain exact-count checked. No broad engine/platform matrix or routine-CI expansion.

## Native policy findings and rendered review

4.0.4 Label agrees with TextParagraph in the tested nonempty samples at zero line spacing.4.7 Label floors each line to the Font height and retains a trailing blank line; native TextParagraph uses tight per-line metrics. Fallback/emoji/blank lines can therefore have different total heights. Tests verify both explicit policies against real native data; the framework does not imitate a second shaper or promise identical widget policy across engine versions. Empty Text deliberately retains one intrinsic font line.

Inspected real form [4.0.4 focus](../../tests/text/evidence/feature/4.0.4/text01-focus.png) and [4.7 focus](../../tests/text/evidence/feature/4.7/text01-focus.png): readable wrapped labels, distinct disabled control, actual light-blue focused Button ring, RTL and scrolling. [4.7 native RTL side-by-side](../../tests/text/evidence/feature/4.7/text01-native-comparison-17.png), [explicit fallback4.0.4](../../tests/text/evidence/feature/4.0.4/text01-native-comparison-26.png) and [scaled fallback4.7](../../tests/text/evidence/feature/4.7/text01-native-comparison-29.png) show Estragon on the left and native Label on the right, including the differing native line metrics. Default gallery Japanese boxes show missing font coverage honestly; explicit fallback proof covers Hebrew/Arabic with known glyph coverage. Supplied Assets remain byte-identical. Content/font-scale captures demonstrate logical reflow, not physical monitor DPI or automatic application-wide scale/scroll policy.

## Accessibility and platform limits

Actual4.0.4 introspection has no AccessibilityServer;4.7 has it and native Control accessibility fields. Native Controls retain their engine semantics; custom Node2D text/generic focus endpoints do not implement complete accessible names/roles/actions/label associations. Focus, keyboard route, disabled behavior and readable authorable labels are verified, not complete screen-reader accessibility. See the contract capability table.

Actual assistive technology, OS IME composition/candidate positioning, physical high-DPI monitors, mobile keyboards, manual interactive smoke, other engines/platforms and full release certification/publication are UNTESTED. Xvfb reports an X11 IME capability, not actual composition proof. Rich text, a multiline editor, CSS inheritance and automatic OS font scaling are outside this issue.

## Retained development failures and provenance

[Development artifacts](../../tests/text/evidence/development/): the first collector's frontend assertions passed but its success marker had an appended count; the strict exact-line guard failed and the fixture was corrected. The earlier editor fixture retained two Radio output paths; strict unexpected-error validation rejected it. It was stopped after diagnosing the fixture, never called a pass. The corrected fixture observes actual nonempty TextLayout code/maps/cache. Pack/reload instances are renamed and isolated instrumentation only runs on the authored root, preventing a second nested probe.

An earlier broad regression completed all4.0 native stages but its final source-identity guard rejected the overall run after local fixture-fix commits changed HEAD. That run remains FAIL, with raw results and manifest preserved. Final feature and regression above run on the same fully frozen3d0617c and pass all final audits. The expanded native Label comparison first exposed the real4.7 metric distinction; that earlier failed/partial development log is retained. Bind-mounted scratch copies were also truncated during development and stopped; final collectors use isolated native `/tmp` consumers from exact source reads and immutable payload audits.

One earlier policy run overlapped the source-freeze commit and failed the reviewed-checkout identity assertion; a fresh unchanged committed run passed all30. Raw engine logs retain their original trailing whitespace and EOFs; the source/documentation whitespace audit excludes only this exact evidence directory, rather than rewriting those bytes. No source/payload/diagnostic guard was weakened. Later changes after that pass were fixture instrumentation/path fixes; final delivery policy/diff/UID/map audits are recorded on the live PR. No automatic merge or successor work.
