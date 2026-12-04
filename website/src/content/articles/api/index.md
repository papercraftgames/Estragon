---
section: api
slug: index
order: 0
title: Estragon API
description: Look up the public Gogo, GGX, layout and native control contracts.
sources: [README.md, docs/GOGO_LANGUAGE.md, docs/NODE_UI.md, docs/NODE_RUNTIME.md, docs/EDITOR.md]
---

## Reference by task

| Area | Public coverage |
| --- | --- |
| [Composition](/api/composition/) | `Element`, GGX properties/signals/children, spreads, keys, named IDs and `render_complete`. |
| [Layout](/api/layout/) | `Estragon2D`, `EstragonComponent2D`, Box, HBox, VBox, Spacer, Grid, sizes, positioning, responsive recipes and lexical presets. |
| [Surfaces and scrolling](/api/surfaces/) | Box-model paint, Rect, per-side insets, textures, clipping and scrollbar settings. |
| [Text and buttons](/api/text-buttons/) | Text, Button, Toggle, Checkbox, text shaping settings and common focus methods. |
| [Input and choices](/api/choices/) | Input, RadioGroup, Radio, Select and Option. |
| [Numeric controls](/api/numeric/) | Slider, NumberInput and IntegerInput. |
| [Typed data](/api/data/) | `@bindable`, typed automatic `value` binding, `ArrayCollection[T]`, hydration and serialization. |
| [Entries and adapters](/api/spatial/) | `Estragon3D`, `EstragonComponent3D`, `EstragonNative2D`, `EstragonNative3D` and native layout lifecycle. |
| [Editor and installation](/docs/editor/) | Godot plugin workflow and Live View. See also [installation](/docs/get-started/). |

## Resolve classes

Use the registered `Estragon…` class names after Godot indexes the addon. Alternatively, preload the listed Script path from your installed `addons/estragon/` and use an ordinary lexical alias. The relative path starts from the generated script directory. Names such as `HBox` and `Input` in examples are explicit aliases. Godot classes and singletons preserve their ordinary meaning in scopes without an alias.

Each page names its audited source revision. The [source manifest](/docs/source-manifest.json) identifies the source files and exact excerpt ranges.

## Scope

This reference covers authored language, layout, control, data and editor interfaces. Native Godot API details, implementation hooks, generated metadata, private delegates, testing counters beyond the documented diagnostics and historical prototypes are outside this inventory. The [guides](/docs/#godot-compatibility) distinguish the Godot 4.0+ target from tested Linux engines and platform boundaries.
