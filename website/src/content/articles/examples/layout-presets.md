---
section: examples
slug: layout-presets
order: 6
title: Reuse layout presets
description: Declare a nested Grid, set named-area defaults and mount the result in a native scene.
sources: [examples/layouts/Layouts.gogo, examples/layouts/Layouts.tscn, examples/layouts/Header.gogo, examples/layouts/Library.gogo, examples/godot_button.gd, docs/LAYOUT_DECLARATIONS.md, docs/RESPONSIVE_LAYOUT.md]
example: {"group":"layout","source":"examples/layouts/Layouts.gogo","sourceSha256":"6e06b10ab67391f9bd4331b8b2ecc618451491f2cfc3db2040de45be6bf809c3","scene":"examples/layouts/Layouts.tscn","sceneSha256":"90b031825d77dac811fbeb8e02b42a99b7c391237fadf7d1838a152ea48141f7","installed":"checkout","proof":{"report":"docs/evidence/E03_PAIRED_NAMES.md","revision":"d59b0cf6982915b9b7228dc0ba8b54bb599c4f0c","engines":["Linux 4.0.4","Linux 4.7.0"],"qualification":"The paired layout editor regression builds and runs the authored gallery with its registered presets and current implicit binding form."},"capture":{"path":"tests/layouts/paired_evidence/final-editor/4.7/layout-game-640.png","sha256":"e164a8c1d459c010edb7dde34dcb8f180021a789a5de5258d16a0d1a3479bacb","engine":"Linux 4.7.0","alt":"Native layout gallery with a spanning header, side grid, controls and a footer.","caption":"Layout Play regression at d59b0cf."}}
snippets:
  - {"id":"preset-matrix","title":"Declare nested presets and repeated areas","note":"The declaration range uses imports, caption, tint and options from the full host.","path":"examples/layouts/Layouts.gogo","from":23,"to":35,"sha256":"bcaf98a9b38bf8dd56f2141185ad8f1a7b6d32a66d2e42b4ef17c67afd41ea32","lang":"gogo"}
  - {"id":"preset-use","title":"Mount a preset and override the Side width","note":"The full build_view continues with Body, Footer, handlers and closing tags.","path":"examples/layouts/Layouts.gogo","from":47,"to":56,"sha256":"d9399a01dda068a7f39701080ee5e85f147d347c216ea0b254bf36bf882ba341","lang":"gogo"}
  - {"id":"exported-layout","title":"Export layout defaults from a companion model","note":"This entire companion declaration supplies exported instance properties. The gallery owns a typed Library instance.","path":"examples/layouts/Library.gogo","from":1,"to":6,"sha256":"1c3812c3792db7e87a2b892a80588e225fd43af324843ffb50bf0698e8161205","lang":"gogo"}
---

## Try it

Run the layout gallery. Look for the full-width Header, the Side Grid spanning
two rows and the native button in Body. Resize the window to change room given
to the fractional track. Click **Controlled native toggle** to exercise the
existing Bool model without replacing the Grid.

## Read the code

- [The named matrices](#preset-matrix) declare `Side` and `App`. Repeating
  `Header` across two cells spans a row. Repeating `Side` on successive lines
  spans two rows.
- [The use site](#preset-use) builds a native Entry and mounts the declared
  `App`. The Side use sets `width="auto"` so the cell can give it its stretch
  allocation. Layout declarations alone mount no Nodes.
- [The exported library](#exported-layout) provides typed instance bindings.
  A typed `library` receiver supplies the named exported area tags in the full view.

Continue with [responsive Grid and Wrap](/examples/responsive-grid/), or look up
the [Grid and presets contract](/api/layout/#grid-and-presets).
