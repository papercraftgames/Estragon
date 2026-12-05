---
section: docs
slug: state
order: 6
title: State and reactivity
description: Keep model state authoritative while Estragon updates and retains native views.
sources: [docs/BINDABLE_PROPERTIES.md, docs/CORE01_REACTIVITY.md, docs/TWO_WAY_BINDINGS.md, docs/TYPED_DATA.md, docs/COMPONENT_IDS.md, examples/checkbox/Checkboxes.gogo, examples/checkbox/Checkboxes.tscn, examples/data/Inventory.gogo]
snippets:
  - {"id":"bool-paths","title":"Direct path, local snapshot and computed Bool","note":"These lines omit the outer view, imports and model declaration. The full scene conditionally renders the group only when the model exists.","path":"examples/checkbox/Checkboxes.gogo","from":24,"to":30,"sha256":"bfccaf9de8c6dd6c676316e049906fb911ea1909e666ceb845057c37cd9daee7","lang":"gogo"}
---

## Read state in the render function

A GGX-bearing function observes bindable getters that the current execution actually reads. A change schedules the interested render work. The reconciler updates native Nodes in place where their type and position or sibling key remain compatible. Compatible controls can retain focus or caret state. Conditional removal and identity replacement follow native lifetime.

Pass state explicitly to ordinary helpers in a render. Their cached results depend on their arguments, while GGX functions can observe getters when building descriptions. Put writes and side effects in event and lifecycle handlers.

[Try the Counter](/demos/counter/) to see a bindable write update a retained Godot label.

## Connect a typed value

Use a direct writable observable field path and a matching endpoint type. The checkbox excerpt contrasts a direct model path with a local snapshot and a computed expression. The direct path writes real edits back. Snapshot and computed values only display results. A compatible observable parameter path also works.

Control notifications are synchronous. A model update projected into a control suppresses automatic echo through that binding. Replacement or unmount disposes the corresponding edit writer. If a model can be null, conditionally omit its bound field until it is available.

## Update collections or hydrate plain data

Replace a raw Array or Dictionary reference through a bindable setter when its contents need to invalidate a view. For in-place observable ordered edits, use `ArrayCollection[T]`. It can notify on structure and on eligible class-wide bindable item changes. Use stable keys for list identity.

Typed Gogo declarations can hydrate supported Dictionaries and Arrays into data-model types. Generated `to_data()` returns the supported plain shape. The [typed data API](/api/data/) lists defaults, validation and collection methods.
