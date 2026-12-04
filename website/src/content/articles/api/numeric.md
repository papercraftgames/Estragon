---
section: api
slug: numeric
order: 6
title: Numeric controls
description: Exact float and int values through native Slider and SpinBox endpoints.
sources: [docs/NUMERIC_INPUT.md, docs/TWO_WAY_BINDINGS.md, docs/FOCUS_KEYBOARD.md, addons/estragon/runtime/node/slider.gd, addons/estragon/runtime/node/number_input.gd, addons/estragon/runtime/node/integer_input.gd, addons/estragon/runtime/node/internal/numeric_contract.gd, addons/estragon/runtime/node/internal/value_control.gd, examples/values/Values.gogo, examples/values/Values.tscn]
snippets:
  - {"id":"typed-ranges","title":"Float and int controls in one layout","note":"This Grid omits the enclosing view, aliases and typed model. Run Values.tscn to exercise both Slider axes and the native numeric inputs.","path":"examples/values/Values.gogo","from":36,"to":43,"sha256":"b2ac390980d1179735cf33c4f4a6289e79cd2f910dfe06f68549236636ca9681","lang":"gogo"}
---

## Classes and values

| Registered class | Script, endpoint and type |
| --- | --- |
| `EstragonSlider` | `runtime/node/slider.gd` hosts a native HSlider/VSlider with a float value. `orientation: String` is `"horizontal"` by default or `"vertical"`. |
| `EstragonNumberInput` | `runtime/node/number_input.gd` hosts a native SpinBox with a float value. |
| `EstragonIntegerInput` | `runtime/node/integer_input.gd` hosts a native SpinBox with an int value. |

Preload the Script for a short lexical alias, or use the registered class. Each class has `min_value`, `max_value`, `step` and `value` in its exact type. Their defaults are 0, 100, 1 and 0 respectively, represented as float for Slider and NumberInput. **`value_changed(previous, value)`** takes two floats for those controls and two ints for IntegerInput. Same canonical value assignments are quiet.

`min_value <= max_value` and all numeric configuration must be finite. Use a float step of 0 for continuous values or a positive float for discrete steps. Integer step is at least 1, and integer fields stay within ±(2^53−1), the exact range of the native double storage. Orientation has no effect on value type.

## Author canonical ranges

Native setters clamp to the range, snap to the zero-origin step lattice with midpoint ties toward positive infinity, then clamp again. Endpoints remain legal even when off the lattice. Give GGX canonical values already within range and on the lattice or at an endpoint. Invalid desired values, types or configurations reject together and preserve the previous usable view. Range changes and the bound model should arrive with a valid corresponding value. The [implicit value path](/api/data/#implicit-values) requires the matching exact numeric type.

## Edit and focus

SpinBox editing uses native expression parsing and commits through Enter or focus change. Escape restores the committed value and releases focus. An actual external value change takes authority over pending text. Slider native input handles track clicks, drag, wheel and the usual navigation keys. Compatible Slider orientation changes keep the host and bindings while replacing the internal axis endpoint.

Each numeric control has `disabled`, `read_only` and `invalid` Bools (default false), `focus_mode` (All), `font_size` (20) and `color` (white). Read-only retains eligible focus and prevents edits. Disabled controls yield wheel input to eligible ancestor scrolling. Use `get_native_control() -> Control` for the Range/SpinBox and `get_focus_control() -> Control` for actual native focus. Numeric focus and wheel routing share the [normal GUI rules](/docs/controls/#test-focus-and-input).
