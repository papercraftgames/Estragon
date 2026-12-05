---
section: examples
slug: responsive-grid
order: 7
title: Reflow a Grid and Wrap
description: Resize a native gallery and watch a wrapped row and nested Grid respond to available space.
sources: [examples/responsive/ResponsiveGallery.gogo, examples/responsive/ResponsiveGallery.tscn, examples/responsive/NestedResponsive.gogo, examples/godot_button.gd, docs/RESPONSIVE_LAYOUT.md, docs/PARENT_PERCENTAGES.md]
example: {"group":"layout","source":"examples/responsive/ResponsiveGallery.gogo","sourceSha256":"f0a2867685a727ffe2ad8d88864bd9ae2b6e08da147df2203836427c958bf5a6","scene":"examples/responsive/ResponsiveGallery.tscn","sceneSha256":"6ac6ff7928cb91e982b5141e572a6bdc3436249d28671792f5300ceff324d369","installed":"checkout","proof":{"report":"docs/evidence/LAYOUT03_RESPONSIVE_RECIPES.md","revision":"594041f7130a73ce213a5390a5b471dd119053c9","engines":["Linux 4.7.0"],"qualification":"The pinned 4.7 regression passed the legacy gallery compiler, rendered runtime and editor checks. The recorded 4.0.4 Cards failure is outside this tutorial’s verified engine coverage."},"capture":{"path":"docs/evidence/l0910/focused/4.7/responsive-640.png","sha256":"4d1351ab46427657b118a6d7ffb167dfb2efd52711d6fadd159e2698a0a3965f","engine":"Linux 4.7.0","alt":"The native responsive gallery with wrapped Cards above the named Grid.","caption":"Earlier paired layout milestone capture at 9de6acf on pinned 4.7."}}
snippets:
  - {"id":"track-values","title":"Name the Grid areas and tracks","note":"The reactive properties are declared on the full gallery host.","path":"examples/responsive/ResponsiveGallery.gogo","from":15,"to":17,"sha256":"a85a56a17f2500151fb6b12a0401ee27c619f34d33ed24e6869d28bf4e1f0b52","lang":"gogo"}
  - {"id":"responsive-view","title":"Wrap keyed Cards above a named Grid","note":"These lines omit the final automatic Grid and closing view tags. The full host supplies imports, state and handlers.","path":"examples/responsive/ResponsiveGallery.gogo","from":24,"to":40,"sha256":"28c83f09e9b497df1757b3bd3c89adb4912327ecf1e3cf28c4eb2be185f99a03","lang":"gogo"}
  - {"id":"nested-wrap","title":"Wrap children inside the allocated Grid cell","note":"This method belongs to NestedResponsive.gogo, an authored companion with its own explicit imports and handler.","path":"examples/responsive/NestedResponsive.gogo","from":8,"to":13,"sha256":"7d504237554115e69e5bfad30ca51a21b991c364aff1777f0f1084ec13ba3005","lang":"gogo"}
---

## Try it

Run with pinned Godot 4.7.0. Narrow the game viewport until the Cards row wraps,
then widen it. The independent top row recalculates its lines. In the named
Grid, the header spans both columns, the fixed sidebar keeps its track width,
and the main track and its nested Wrap receive the remaining room, subject to
their native minimums.

The older Linux 4.0.4 gallery runner has a recorded Cards callback failure.
The separate named-area breakpoint fixture has paired Linux evidence, linked
from [responsive recipes](/api/layout/#grid-and-presets).

## Read the code

- [Track configuration](#track-values) declares a fixed sidebar, one fractional
  main column and named areas. The repeating header name creates the span.
- [The parent view](#responsive-view) uses a keyed list for the Cards and forwards
  the Grid's state with an ordered spread. The nested component is placed
  through its `area` value.
- [The nested wrap](#nested-wrap) uses auto size so the Grid can allocate the
  cell. Its own children wrap using the width that reaches that component.

Read [layout and lengths](/api/layout/) and try
[wrap, styling and native scrolling](/examples/text-and-scroll/).
