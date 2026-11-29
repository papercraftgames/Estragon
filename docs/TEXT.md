# Native text layout — TEXT-01

[Issue #205](https://github.com/papercraftgames/Estragon/issues/205) extends EstragonText and its Button/Toggle/Checkbox/Radio descendants. Godot `TextParagraph`/`TextServer` owns glyph shaping, Unicode bidi, grapheme/word breaking, font fallback and drawing. There is no framework text shaper or hidden Label tree. Native Input/Select/numeric endpoints continue to delegate editing, caret/selection, text shaping and platform IME to Godot LineEdit/OptionButton/SpinBox.

## Authoring

```gogo
<Text width="100%" autowrap_mode={TextServer.AUTOWRAP_WORD_SMART}
      text_direction={TextServer.DIRECTION_AUTO} language=""
      font_size={20} color={Color("#dce8ef")}>
    A field description that wraps before the next form input.
</Text>
<Text width="240px" autowrap_mode={3} language="ar"
      text_direction={TextServer.DIRECTION_RTL} horizontal_alignment={2}
      text="مرحبا بالعالم — نموذج عربي 123" />
```

| Property | Contract |
| --- | --- |
| `autowrap_mode` | Native TextServer OFF=0 (default), ARBITRARY=1, WORD=2, WORD_SMART=3. OFF still respects explicit line breaks. WORD permits an unbreakable word to overflow; SMART also breaks long words at native grapheme boundaries. |
| `text_direction` | TextServer AUTO=0 (default), LTR=1, RTL=2; independent of physical alignment. |
| `horizontal_alignment` | Native LEFT=0 (default), CENTER=1, RIGHT=2, FILL=3; applied within the available content width. |
| `language` | Native shaping language code, default empty. This is distinct from translation lookup. |
| `localize` | Default true: translate the authored `text` key with Node.tr. Translation notifications invalidate measure/draw. False preserves literal text. No automatic string extraction tooling is added. |
| `font`, `font_size`, `color` | Explicit local Font resource, positive logical pixel size (default20), Color. No inheritance or theme cascade. Font.changed remeasures; color only redraws. |

Use an explicit FontVariation/FontFile fallback chain when glyph coverage matters. Glyph availability depends on those fonts and the active Godot backend; neither Unicode input nor a nonzero extent proves every character is present. Missing Japanese glyph boxes in the default gallery are a truthful font-coverage limitation, not shaping support for a nonexistent font. Supplied Assets are unchanged.

## Measurement and lifecycle

Wrapped height is natural content height at the existing core's definite, allocated or bounded content width, after border/padding/scroll gutters. Grid cells, stretched column children, nested natural wrappers, explicit/max widths and paired edges use the same bounded measure→slot→remeasure path. Checkbox/Radio subtract the indicator/gap before shaping. Button centers its label vertically and retains the complete native focus/hit border-box. Native paragraph metrics include fallback ascents/descents and explicit blank lines, using native tight paragraph metrics. Comparisons against Label use the same font/size/direction and zero line spacing:4.0.4 agrees in the tested samples;4.7 Label floors each line to Font height and retains a trailing blank line, so fallback/empty/emoji lines can be taller than TextParagraph. These are explicit native widget policies, not a second shaper. Empty text retains one font line of intrinsic height. A trailing newline follows TextParagraph's native behavior.

Unconstrained text stays intrinsic. Wrapping needs a finite width; an auto axis is not an invented percentage reference. Row layout retains its existing preferred-size/grow rules and does not add flex-shrink: assign a width, percentage or appropriate Grid track when a label must share a bounded row with another control. WORD/off text and native minimums may deliberately overflow. Zero content width has finite metrics and does not paint. Width/height/min/max remain border-box constraints; ordinary clipping/scrolling govern explicit small heights.

The pure core emits a numeric intrinsic-width request only during dirty measurement; its coordinator delegates the native measurement to the existing widget. It retains no Font, CanvasItem or SceneTree dependency. Natural and last constrained native paragraphs are cached; width changes rebreak the constrained paragraph, content/font/language/locale changes discard caches, color/unrelated redraws reuse them. No idle polling/glyph measurement. Font subscriptions disconnect on tree exit and caches refresh on reentry; packed scenes contain authored properties, not shaped caches or transient GUI delegates.

Font sizes and layout are logical pixels. Native Window content scaling/viewport changes reflow through the existing signals. Tests simulate2× font size and1.5× content scaling, not physical monitor DPI, OS text-scale settings or universal raster quality. Applications choose their explicit font-scale policy.

## Accessibility audit and boundaries

| Primitive | Current behavior / limit |
| --- | --- |
| Focus and keyboard | Shared native GUI owner; visible focus ring on Button/Toggle/Checkbox/Radio, real Tab/accept route, disabled exclusion and native editing. See [focus](FOCUS_KEYBOARD.md). Wrapping preserves endpoint identity and measured geometry. |
| Readable labels | Native shaping, wrapping and explicit local foreground/background let applications author readable labels. Contrast, accessible wording and font coverage remain application choices. Disabled labels use existing local dimming. |
| Native API | Official4.0.4 has no AccessibilityServer/Control accessibility fields. Pinned4.7 has AccessibilityServer and Control accessibility properties. API availability is recorded from actual engine introspection. |
| Screen readers | Native Controls provide engine-defined semantics where available. Estragon's Node2D text and generic transparent focus endpoints do **not** provide a complete accessible semantic tree, control roles/actions or automatic label associations. Use actual native Controls when these semantics are required. No complete cross-platform accessibility claim. |
| Platform evidence | Real assistive technology, OS IME composition/candidate positioning, mobile keyboards, physical high-DPI hardware and platforms other than the two approved Linux engines remain UNTESTED. Xvfb keyboard/Unicode tests cannot establish these. |

Godot API sources: [TextParagraph4.0](https://docs.godotengine.org/en/4.0/classes/class_textparagraph.html), [TextServer4.0](https://docs.godotengine.org/en/4.0/classes/class_textserver.html). Runtime capability snapshots and native Label comparisons are retained in [paired evidence](evidence/TEXT01_NATIVE_TEXT.md). [Runnable gallery](../examples/text/TextLayout.gogo), [collector](../tools/check-text.ts).
