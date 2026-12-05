---
section: examples
slug: value-controls
order: 4
title: Link typed native inputs
description: Use one float model for two sliders and a number input, alongside String and int controls.
sources: [examples/values/Values.gogo, examples/values/Values.tscn, examples/values/Model.gogo, examples/values/Item.gogo, docs/NUMERIC_INPUT.md, docs/SELECT.md, docs/TWO_WAY_BINDINGS.md]
example: {"group":"state","source":"examples/values/Values.gogo","sourceSha256":"3e269d681b2c7a0f1ff8e2ce6ee6faf9047e4f874a013ee0af696d33f103155d","scene":"examples/values/Values.tscn","sceneSha256":"d28bb84faa04cd03cad3a684f4545a63b1ebb1012ef2cf9792dc490554542675","installed":"checkout","proof":{"report":"docs/evidence/UI05_VALUES.md","revision":"a430ffb8ba3eba403c19effbb76c5f847423e4dc","engines":["Linux 4.0.4","Linux 4.7.0"],"qualification":"Paired native acceptance exercised both slider axes, typed SpinBox editing and native menu selection on these authored files."},"capture":{"path":"tests/value/evidence/final/4.7/numeric-gallery.png","sha256":"23f720658c53908e49110a99155a462894e80d30435d30ef710afd0320dde843","engine":"Linux 4.7.0","alt":"The Godot value gallery with a dropdown, horizontal and vertical sliders, and number fields.","caption":"UI-05 controls acceptance at a430ffb."}}
snippets:
  - {"id":"typed-model","title":"The observable value model","note":"This companion file is preloaded by Values.gogo and stored as a typed model on the host.","path":"examples/values/Model.gogo","from":1,"to":5,"sha256":"b238b6ad9f77e44ab72e2f91baa2b45703ae584f782b303941360f7312e2cc87","lang":"gogo"}
  - {"id":"select-items","title":"Use keyed item descriptions in a Select","note":"This subtree uses the typed model, Option callback and collection in the complete file.","path":"examples/values/Values.gogo","from":33,"to":35,"sha256":"2db4f9c4b2a184f130ccecb6f4c4f6b8cc48f0bd5b475c7ab9a14f393ae7daa5","lang":"gogo"}
  - {"id":"typed-ranges","title":"Share float state and keep integer state typed","note":"The enclosing Entry, component aliases and typed model are in the complete example.","path":"examples/values/Values.gogo","from":36,"to":43,"sha256":"b2ac390980d1179735cf33c4f4a6289e79cd2f910dfe06f68549236636ca9681","lang":"gogo"}
---

## Try it

1. Drag the horizontal slider. The vertical slider and **Number** field reflect
   the same volume. Click into Number, enter a value within its range and press **Enter**.
2. Change **Integer** and look for the new lives count at the bottom. It is stored
   as an int, separately from the float volume.
3. Select **Explore** or **Build** from the menu. The model receives the
   selected item's String ID. The disabled **Repair** option cannot be selected.

## Read the code

- [The authored model](#typed-model) defines `mode: String`, `volume: float`
  and `lives: int` as observables through class-level `@bindable`.
- [The controls](#typed-ranges) share direct typed `value` paths. Use canonical
  endpoints and steps. Both sliders and NumberInput bind to the float. IntegerInput
  binds to the int.
- [Select](#select-items) consumes keyed Option data through a callback.
  The menu projects the selected String. The gallery also contains a local
  numeric snapshot, which only projects its value to the control.

Read the [numeric API](/api/numeric/), [Input and choices](/api/choices/) and
[implicit value rules](/api/data/#implicit-values). Next, populate a view from
[observable item data](/examples/typed-data/).
