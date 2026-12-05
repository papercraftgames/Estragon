---
section: examples
slug: keyed-components
order: 3
title: Retain keyed components
description: Reorder real native buttons and focus a typed component after reconciliation.
sources: [examples/core_reactivity/Named.gogo, examples/core_reactivity/Named.tscn, docs/COMPONENT_IDS.md, docs/CORE01_REACTIVITY.md]
example: {"group":"state","source":"examples/core_reactivity/Named.gogo","sourceSha256":"4d377563ee540cc460a4e8516e21b425dacf27cc5008318c71e54e4bc5c564f1","scene":"examples/core_reactivity/Named.tscn","sceneSha256":"eacb190505ca19a9d85d33b029ec41b244c04e1d15900b66d95a720e4a2f3121","installed":"checkout","proof":{"report":"docs/evidence/CORE03_COMPONENT_IDS.md","revision":"7c5bdc2991d3c6eabab2755b58ce7a31084385af","engines":["Linux 4.0.4","Linux 4.7.0"],"qualification":"The paired acceptance exercised keyed reorder, native focus, conditional ID clearing and restoration on these authored gallery files."},"capture":{"path":"tests/core_reactivity/id_evidence/feature-4.7/core03-named-components.png","sha256":"5e5fa3b7ba88822c9af530bf90f28bfe9797782eb3a2cf1a892d5ffd329d56c8","engine":"Linux 4.7.0","alt":"Native Input, reorder buttons and retained item buttons in the Named Components game.","caption":"Named component acceptance capture at 7c5bdc2."}}
snippets:
  - {"id":"reorder","title":"Replace the bound array on reorder","note":"This handler uses the host items array, declared earlier in the full file.","path":"examples/core_reactivity/Named.gogo","from":26,"to":29,"sha256":"fa555e75a021b45f9e3b1c4b58cb291ae19f26cf0f72e6f63295c183ead7af8e","lang":"gogo"}
  - {"id":"row-key","title":"Keep identity separate from the typed ID","note":"The helper needs the Button and Element aliases. The full view mounts one result per item.","path":"examples/core_reactivity/Named.gogo","from":34,"to":35,"sha256":"1e8eee506f177cf8d229b48180f60eafc760acadbe9e2357f534121b4113a3a1","lang":"gogo"}
  - {"id":"mapped-children","title":"Map stable children and conditionally mount a label","note":"This selection is inside the view. The source includes the enclosing VBox and state.","path":"examples/core_reactivity/Named.gogo","from":50,"to":51,"sha256":"79f406af72045e14a2c2d5c231a51839906a8d72d25ccd8adc83efceb5fedc54","lang":"gogo"}
---

## Try it

1. Type in the native Input. Click **Reverse keyed items** to reorder the item
   buttons without rebuilding them from scratch.
2. Click **Focus last item**. Focus goes to the last rendered item in the
   current order.
3. Click **Clear / restore** twice. Removing all items clears the published
   item ID. Restoring the list makes it available again. **Details** separately
   toggles the conditional label.

## Read the code

- [The reorder handler](#reorder) copies and reverses the array, then assigns it
  back through the bindable setter.
- [The row helper](#row-key) uses `key={item}` for sibling identity and
  `id="item_button"` for the typed member. One declaration mounts multiple
  buttons. The ID refers to the last current occurrence.
- [The mapped children](#mapped-children) use the same helper after reordering.
  The optional label's conditional can yield null. A `render_complete`
  connection in `_ready()` lets the host use its first mounted Input.

Read the [identity and completion API](/api/composition/) and continue with
[typed inputs](/examples/value-controls/).
