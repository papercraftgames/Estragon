---
section: api
slug: text-buttons
order: 4
title: Text, buttons and toggles
description: Native labels, primary activation, Bool values and shared focus methods.
sources: [docs/TEXT.md, docs/NODE_UI.md, docs/STYLING.md, docs/CHECKBOX.md, docs/FOCUS_KEYBOARD.md, docs/BUTTON_IMPORTS.md, addons/estragon/runtime/node/text.gd, addons/estragon/runtime/node/button.gd, addons/estragon/runtime/node/toggle.gd, addons/estragon/runtime/node/checkbox.gd, examples/text/TextLayout.gogo, examples/text/TextLayout.tscn, examples/checkbox/Checkboxes.gogo, examples/checkbox/Checkboxes.tscn]
snippets:
  - {"id":"rtl-text","title":"Wrap and align right-to-left text","note":"This label is inside the TextLayout Grid. The imports, width allocation and font size model are in the linked gallery.","path":"examples/text/TextLayout.gogo","from":22,"to":22,"sha256":"50b649c22e674856bc4ae3dd527c18fa9c995c8c07d2374761cc3e6e5d679b8c","lang":"gogo"}
  - {"id":"checkbox-and-toggle","title":"Checkbox and Toggle share a Bool","note":"These two Nodes belong inside a render method with the corresponding aliases, a typed model, and the pressed handler defined by Checkboxes.gogo.","path":"examples/checkbox/Checkboxes.gogo","from":25,"to":26,"sha256":"bb7e0027159c1fe20dfaa4bdec1a590bf53932dd37f1f8475ed1d21476532fa4","lang":"gogo"}
---

## Text

`EstragonText` is the registered label class. Preload `runtime/node/text.gd` as `Text` if using the shorter tag. Text can use a native String attribute or supported literal body text. The assigned width governs wrapping and dependent natural height.

| Property | Type, default and choices |
| --- | --- |
| `text`, `language` | String, empty. Language is the shaping language tag. |
| `font`, `font_size`, `color` | Font (`ThemeDB.fallback_font`), positive int 20 logical px, Color white. |
| `autowrap_mode` | Native int TextServer enum, OFF 0 by default, ARBITRARY 1, WORD 2, WORD_SMART 3. |
| `text_direction` | Native int TextServer enum, AUTO 0 by default, LTR 1, RTL 2. |
| `horizontal_alignment` | Native int alignment enum, LEFT 0 by default, CENTER 1, RIGHT 2, FILL 3. |
| `localize` | Bool `true`. Applies native translation using the authored text key. |

OFF still respects explicit line breaks. WORD can overflow on an unbreakable word. WORD_SMART can break at native grapheme boundaries. Text shaping and glyph fallback belong to Godot. Use fonts with the glyph coverage you need.

## Button

`EstragonButton` (`runtime/node/button.gd`) extends Text. Alias it explicitly when using the short `Button` tag. The unaliased tag resolves to Godot Button. Button adds `disabled: bool = false`, `focus_mode: int = Control.FOCUS_ALL`, and local `hover_background_color` (`#505050`), `pressed_background_color` (`#252525`) and `disabled_background_color` (`#303030`). The default background is `#383838` with 14px horizontal and 8px vertical padding.

Connect **`button_down()`**, **`button_up()`**, **`pressed()`**, **`focus_entered()`**, and **`focus_exited()`** to named handlers. Accepted primary pointer or focused `ui_accept` input sends down at the start and up at the end, including cancellation. A completed short click sends down, up, then pressed. Native overlapping Controls keep GUI priority.

| Property | Type and default |
| --- | --- |
| `auto_repeat` | Bool `false` |
| `repeat_delay` | Float `0.4` seconds |
| `repeat_interval` | Float `0.08` seconds |

Set `auto_repeat` to emit `pressed()` after the delay and again at each interval. Releasing after a repeat sends only up. Leaving the hit area suspends repeat and reentry restarts the delay. Disabling, hiding, losing focus or cancellation ends the hold. Durations accept finite positive values. Try holding **+** in the [native Counter](/examples/counter/).

## Toggle and Checkbox

`EstragonToggle` (`runtime/node/toggle.gd`) extends Button. `EstragonCheckbox` (`runtime/node/checkbox.gd`) extends Toggle. Both add `value: bool = false` and **`value_changed(previous: bool, value: bool)`** with two Bool arguments. `checked_background_color` controls the checked skin. Toggle uses a checked color of `#227a60` by default and paints a checked surface and underline. Checkbox paints a square/checkmark beside its label. A Checkbox's natural square is at least 16 logical pixels or the label font size.

Down, up, pressed and focus signals remain available. Toggle, Checkbox and Radio always activate once on a completed release, even when `auto_repeat` is set. Real Bool changes notify synchronously, including independent programmatic assignments. Link a typed observable Bool through the [implicit value contract](/api/data/#implicit-values).

## Common focus methods

Button descendants, Input, Select and numeric controls expose `grab_focus()`, `release_focus()`, `has_focus() -> bool` and `get_focus_control() -> Control`. Use `Control.FOCUS_NONE`, `FOCUS_CLICK` or `FOCUS_ALL`. Most interactive widgets default to All. The returned endpoint is the current runtime native delegate or null outside its active lifecycle. Keep custom code independent of private child names. See the [focus guide](/docs/controls/#test-focus-and-input).
