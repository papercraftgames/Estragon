# GOGO-01 #209 — consistent native GGX highlighting

This implements [#209's updated sole approved scope](https://github.com/papercraftgames/Estragon/issues/209): correct existing GGX highlighting. Base: owner-merged #252/main `b10699ef6c757a2e8868431759dcb1d419dee7ac`. No new syntax or second ergonomics feature; optional syntax stays with #214. The unconfirmed save wait-cursor report and #247 remain separate.

## Cause and bounded fix

A valid47-line Home-shaped fixture reproduces nested Header/Side/Content/Body, bound Input, quoted-width Box, sibling Buttons with attributes/Unicode body text, multiline color/length attributes/comments, native strings and conditional/mapped nested GGX. The regenerated baseline at `7653430` fails 52 of 166 native assertions, with yellow/string-colored tags and attributes beside correctly colored tags. Three concrete causes were identified:

1. Markup quote openers, tag-ending punctuation and expression-closing braces retained `native=true`. The native preview retained GGX punctuation capable of affecting GDScript string state.
2. Writing overlay start/end points over a duplicate native dictionary did not remove native change points *inside* GGX-owned spans.
3. After merging, dictionary insertion order did not always follow columns. Godot draws color runs in insertion order; the old test sorted keys first and hid this error. Real custom-theme capture exposed it on mixed GGX/expression lines. See the official [4.7 TextEdit drawing and dictionary conversion](https://github.com/godotengine/godot/blob/4.7-stable/scene/gui/text_edit.cpp).

Only two production files change. `lexical_context.gd` marks the three GGX boundary categories non-native. `highlighter.gd` removes interior native runs from ordered disjoint half-open GGX spans, applies existing theme roles/restores native boundaries, then returns runs in increasing column order. No lexer/parser/compiler/runtime/scheduler replacement or new grammar. Native GDScript is still delegated where its class can be instantiated (4.7);4.0.4 keeps its existing theme-aware token fallback. Native EditorSettings supplies the palette, including custom preferences. Shared tolerant context, revision caching, completion, tag edits and structural formatting remain the existing implementation.

## Native evidence

Commands run from `/repo` in isolated Linux Docker, self-contained editor/XDG settings, Xvfb/software Mesa, `LIBGL_ALWAYS_SOFTWARE=1`, `LP_NUM_THREADS=2`, and an engine child PATH without contributor tools. Direct immutable Yarn install under node_modules, no copying/symlinking/.gdignore over addon. Only official 4.0.4 and pinned 4.7 binaries, hash-qualified in provenance. User preferences and supplied Assets untouched.

Use `corepack yarn@1.22.22 node --experimental-strip-types`:

```
tools/check-formatting.ts --highlight \
  --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 \
  --engine 4.0.4=/evidence/engine404/Godot_v4.0.4-stable_linux.x86_64 \
  --output /evidence/issue209-review-highlight

tools/check-editor-performance.ts --format \
  --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 \
  --output /evidence/issue209-final-performance

tools/check-editor-performance.ts \
  --engine 4.7=/evidence/engine47/Godot_v4.7-stable_linux.x86_64 \
  --output /evidence/issue209-final-interactions
```

| Run | Exact native source | Result |
|---|---|---|
| Home highlighting + formatter/Play, Linux 4.7 | 56dff3479ca0ccf6553983d670610d167bcef4e1 | PASS: highlighting 142, restored 49; frontend 61/buffer 15/editor 26/restart 2 |
| Same profile, Linux 4.0.4 | same | PASS: highlighting 136, restored 43; same inherited counts |
| Baseline regeneration, Linux 4.7 | 7653430 | Expected FAIL 52/166; old native GDScript behavior and warm cache checks already pass |
| Existing native format/refocus, Linux 4.7 | 56dff3479ca0ccf6553983d670610d167bcef4e1 | PASS 153 checks,108.08 s |
| Existing interactions/completion/paired-tags, Linux 4.7 | same | PASS 72 checks,96.66 s |

The full paired highlighting/Play run took443.66 s. Product addon froze at `257200e`; subsequent native source `56dff3` changes only pixel-evidence sampling. Both engine binary hashes and every installed addon file hash are in provenance. Final docs/evidence commits must match all tested addon hashes. Baseline tests predate the stronger native-order/pixel assertions, so totals differ; no percentage claim is inferred.

Warm direct callbacks: 144 each;4.7 sum7.317ms/max0.702 ms,4.0.4 sum9.309ms/max0.245 ms, with zero rebuilds, lexical scans, format parses, semantic revisions or builds. One changed line rescans exactly the lexical suffix. These tiny functional samples are not broad latency certification.

The final4.7 regression observed large warm no-op actions0.247/0.144 ms, one 241-row changed action426.767 ms, and a necessary saved build653.650 ms. Deterministic work stays bounded: one parse,241 native mutations,1,538 reused authoritative tokens, one logical edit/syntax revision/analysis; necessary saved build validates once with 31 dependency syntax hits/2 misses; unsaved and settled saved refocus skip full builds, invalidations and rescans. Larger-format and deferred costs remain material. These are actual samples, not a claim to preserve one prior machine/session's exact timing or universally remove wait cursors.

Tests check exact code-point spans and native insertion order (without sorting results in the test), tags/attributes/quotes/body/comments/delimiters across lines, escaped native strings, nested expression islands, native stock parity or supported fallback, and an independent injected interior-native-run case. Invalid unsaved escapes remain rejected by current grammar/formatter; incomplete quote edits recover and repaired diagnostics clear. Edits/undo/redo/format/theme changes retain native source and exact color roles. Requested custom colors are verified against the actual active highlighter's EditorSettings; native editor settings notifications refresh the rendered editor, and glyph pixels supplement color-run assertions.

The inherited suite verifies frontend 61/buffer 15/native editor 26/restart 2: literal/suite semantics and refusal, carets/selections/scroll/undo, real menu/Ctrl/Meta actions, current/main invalid unsaved Play rejection, transactional code/maps/UID/timestamp/cache preservation, repair, native rendered game/input at640/1000 sizes and plugin lifecycle. The collector checks exact current fixture/generated source-map content/hash and immutable installed addon bytes/UIDs.

Warm direct callbacks and incremental suffix counters are reported separately from actual rendering. No per-highlight compile/structural parse, second language processor or redundant full-buffer work is introduced. Changed revisions still rebuild the existing masked native preview; this is not a new incremental native-highlighter implementation. Existing #245/#249/#251 work counters remain checked by the proportional existing regressions; no new performance investigation or universal responsiveness claim.

## Provenance, failed attempts and limits

The machine's temporary storage was cleared during continuation. Earlier development results remain in the issue timeline, but their missing logs are not presented as available artifacts. The final pair, baseline and relevant regressions were regenerated. Linux engine copies were recovered from surviving isolated container files and verified against both approved SHA256 values before use. No other engine/platform was tested. Original fixture mistakes (explicit text plus body, unsupported literal escapes, literal-array map form), test-only4.0 raw-string/capability/lazy-scan assumptions and restored-tab race were fixed without expanding grammar. They are historical development failures, not passing acceptance.

Current raw recovery probes remain qualified: `issue209-theme-recovery` passed logical editor assertions but rejected its focused fixture's stale shutdown map. `issue209-theme-palette` validated explicit cleanup, settings identity and palette; it did not prove native custom rendering. Settings notification plus pixel evidence replaced that weak claim. `issue209-final-highlight` was stopped after mixed-island rendering exposed insertion order; `issue209-ordered-highlight` corrected drawing but its extra pixel sampling exposed overly narrow single-grapheme bounds and an RGB tolerance below observed antialiasing differences. `issue209-glyph-probe` retains exact rectangles/requested/observed colors and distances. The final proof samples the full word bounds with a total RGB distance tolerance0.06, far smaller than the differences among the chosen theme roles. Only the tabled final runs establish acceptance. Baseline is intentionally failing, not a regression in final code.

`bun install --frozen-lockfile` PASS (no dependency changes); `bun run check` PASS (TypeScript and 30 policy tests). Exact source audit PASS across all final native addon manifests; 466 paired unique committed script UIDs and 224 canonical addon UIDs. Source diff leaves compiler/runtime, Assets, packages and workflows untouched. Raw archive hashes verified; final documentation changes do not alter tested production bytes.

Automated native default/custom-theme and game captures were inspected. Manual interactive visual smoke: NOT RUN. macOS and all other versions/platforms: UNTESTED. Linux proof does not certify the owner's macOS environment. The unrelated remaining necessary save latency is not a fixed wait-cursor claim. No new CI/release/physical-owner gate, Assets changes, speculative issue, second feature, #214/#247 implementation or automatic merge/publication. #44's narrow accepted hidden never-associated-tab exception remains unchanged.

[Raw exact logs, assertions, captures, package/source/engine hashes and archive manifest](../../tests/highlighting/evidence/README.md). Final documentation/evidence commits do not alter the tested production bytes. Live issue/sole PR owns final head/CI/handoff; review-ready is not Done until owner merge.

## Actual editor captures

Default-theme native baseline (intentionally failing) and final correction:

![Baseline inconsistent native GGX colors](../../tests/highlighting/evidence/issue209-final-baseline/4.7/highlight-default-theme.png)

![Corrected native GGX colors](../../tests/highlighting/evidence/issue209-review-highlight/4.7/highlight-default-theme.png)

The custom preference proof uses intentionally distinct isolated test colors; users retain their own palette:

![Actual custom preference rendering](../../tests/highlighting/evidence/issue209-review-highlight/4.7/highlight-custom-theme.png)
