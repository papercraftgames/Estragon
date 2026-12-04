---
section: api
slug: choices
order: 5
title: Input and choices
description: Single-line text, radio groups and native menu selection with observable Strings.
sources: [docs/INPUT.md, docs/RADIO.md, docs/SELECT.md, docs/FOCUS_KEYBOARD.md, docs/TWO_WAY_BINDINGS.md, addons/estragon/runtime/node/input.gd, addons/estragon/runtime/node/radio_group.gd, addons/estragon/runtime/node/radio.gd, addons/estragon/runtime/node/select.gd, addons/estragon/runtime/node/option.gd, addons/estragon/runtime/node/internal/value_control.gd, examples/input/Inputs.gogo, examples/input/Inputs.tscn, examples/radio/Radios.gogo, examples/radio/Radios.tscn, examples/values/Values.gogo, examples/values/Values.tscn]
snippets:
  - {"id":"input-events","title":"Bind a native Input and its events","note":"This Input uses a typed model, a spread and two handlers declared by the full Inputs scene.","path":"examples/input/Inputs.gogo","from":30,"to":30,"sha256":"faa6bccd74d426bc052e211115135f9956a9127a897615d09981d9f4b19ad07b","lang":"gogo"}
  - {"id":"radio-options","title":"A group of native radio choices","note":"This RadioGroup uses the explicit aliases and the bound String field declared in Radios.gogo.","path":"examples/radio/Radios.gogo","from":39,"to":43,"sha256":"c48d2c269c7dd1ccc025ab62db8aa8645bcfbd4d01d9482ccbfedf0cf126951f","lang":"gogo"}
  - {"id":"mapped-select","title":"Populate a native Select","note":"This Select relies on the Option callback, typed collection and imports above the view method in Values.gogo.","path":"examples/values/Values.gogo","from":33,"to":35,"sha256":"2db4f9c4b2a184f130ccecb6f4c4f6b8cc48f0bd5b475c7ab9a14f393ae7daa5","lang":"gogo"}
---

## Input

`EstragonInput` (`runtime/node/input.gd`) can be used under any explicit alias, for example `TextInput`. The alias `Input` shadows the Godot singleton only in that lexical scope. The control hosts a real native single-line LineEdit.

| Property | Type, default and behavior |
| --- | --- |
| `value`, `placeholder` | String, empty. Placeholder appears when the value is empty. |
| `read_only` | Bool `false`. Permits focus, selection and copy while blocking user edits. |
| `disabled`, `invalid` | Bool `false`. Disabled blocks user focus/edits. Invalid draws a local outline and leaves validation to the app. |
| `font`, `font_size`, `color` | Fallback Font, positive int 20 logical px, white Color. |
| `focus_color`, `invalid_color` | Color `#9cdcff` and `#f17b83`. The invalid outline has priority. |
| `focus_mode` | Native int, `Control.FOCUS_ALL` by default. |

**`value_changed(previous: String, value: String)`** reports real value transitions. **`submitted(value: String)`** follows Enter. **`cancelled()`** follows Escape and releases focus while preserving committed text. **`focus_entered()`** and **`focus_exited()`** reflect native focus. Compatible rerenders can retain the native caret and selection. Only host `value` is the authored state. Use the focus endpoint for native caret APIs. Password and multiline editing are outside this component.

## Radio and RadioGroup

Use `EstragonRadioGroup` (`runtime/node/radio_group.gd`) and `EstragonRadio` (`runtime/node/radio.gd`) as class tags or aliases. The group is a Box defaulting to column direction, with `value: String = ""` and `disabled: bool = false`. Its **`value_changed(previous: String, value: String)`** reports actual selection changes. An empty value selects none. Unmatched, removed or unavailable IDs can remain pending without rewriting the group's String.

Radio extends Button, with a nonempty, unique `value: String` identity within the nearest group. Its initial property default is empty. Provide a valid ID on authored options. `is_selected() -> bool` reads derived selection. Radios still emit inherited `pressed()`. Group disable suppresses user activation without overwriting an option's own disabled flag. The group is one logical Tab stop. Arrow navigation follows row/column orientation, wrapping among eligible options. Home and End choose the endpoints. Bind the group value. Radio identities are one-way.

## Select and Option

`EstragonSelect` (`runtime/node/select.gd`) delegates selection to a real native OptionButton/PopupMenu. Use `EstragonOption` (`runtime/node/option.gd`) as a child record. Each Option needs a nonempty unique `value: String` (initially empty). It also has `text: String = ""`, `disabled: bool = false`, and `hidden: bool = false`. Options have no layout footprint.

Select exposes `value: String = ""`, `placeholder: String = "Choose…"` and **`value_changed(previous: String, value: String)`**. Closed display uses the placeholder while selection is empty or pending. Reordering and native popup indices do not rewrite the model ID. Select accepts `disabled`, `read_only` and `invalid` Bools (default false), `focus_mode` (All), `font_size` (20) and `color` (white). It exposes focus signals/methods and `get_native_control() -> Control`. Read-only permits focus without opening/committing the menu.

Godot owns popup window behavior and placement. Search, multi-select and a custom popup compositor are outside this API. Use the [implicit String contract](/api/data/#implicit-values) for the selection field.
