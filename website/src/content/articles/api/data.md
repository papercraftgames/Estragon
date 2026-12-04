---
section: api
slug: data
order: 7
title: Bindable and typed data
description: Observable properties, exact two-way endpoints and typed ArrayCollection operations.
sources: [docs/BINDABLE_PROPERTIES.md, docs/CORE01_REACTIVITY.md, docs/TWO_WAY_BINDINGS.md, docs/TYPED_DATA.md, addons/estragon/compiler/bindable.gd, addons/estragon/runtime/composition/binding.gd, addons/estragon/runtime/data/array_collection.gd, addons/estragon/runtime/data/state.gd, examples/data/Inventory.gogo, examples/data/Gallery.gogo, examples/data/Gallery.tscn, examples/checkbox/Checkboxes.gogo]
snippets:
  - {"id":"collection-model","title":"A Gogo typed collection model","note":"This model uses the companion Item.gogo type. The source gallery supplies the typed assignments and mounts the UI.","path":"examples/data/Inventory.gogo","from":1,"to":6,"sha256":"783e2da41de4fa408990e1aec8a1d945eb8e8ffe4ef577695f7fa3b7c0e7dd43","lang":"gogo"}
  - {"id":"plain-data-assignment","title":"Hydrate an existing typed model field","note":"This method belongs to the Gallery.gogo host with its typed Inventory field. The complete scene exercises replacement and model updates.","path":"examples/data/Gallery.gogo","from":30,"to":31,"sha256":"8915d25f1b50927babfbbaf5d391af20e5a87a26ff8bde9578a26c49965989ce","lang":"gogo"}
---

## Bindable declarations

Use lowercase `@bindable` on a top-level typed Gogo instance `var`, or before the class declaration to cover eligible owned typed fields. Each adds a typed **`<field>_changed(previous, value)`** native signal. Initializers and equal writes are quiet. Inherited bound fields keep their existing signal semantics. Native type annotations, nullability and normal Godot initialization still apply.

An explicit marker on constants, static or local fields, inferred types or custom accessors is invalid. Class-wide coverage requires eligible declared types and rejects typed custom/deferred forms. The annotation belongs to `.gogo` source. Plain collection mutation remains outside the observable setter.

## Implicit values

| Control endpoint | Writable field and exact type |
| --- | --- |
| Toggle, Checkbox | `value: bool` |
| Input, RadioGroup, Select | `value: String` |
| Slider, NumberInput | `value: float` |
| IntegerInput | `value: int` |

A direct `value={self.model.field}` or typed parameter property path binds both ways when both endpoints are writable, observable and have the same type. A local snapshot, index, calculation, call or spread value projects one way. Option and Radio identity fields remain one-way. A same-named native signal alone does not make an arbitrary property observable. Authored assignments use `value`. The former explicit binding attribute is unsupported.

On real value changes the native setter synchronously notifies. Reconciliation coalesces deferred view changes. Projection keeps public control notifications while guarding automatic writeback to the model. Stale bindings stop accepting changes after model replacement or unmount. Guard nullable paths by conditionally omitting the binding. A present null source rejects the desired commit and retains the previously mounted view.

## ArrayCollection

`ArrayCollection[T]` is a Gogo type for ordered observable data. Native callers can explicitly preload `runtime/data/array_collection.gd` with a Script or Variant-type element descriptor. The collection is RefCounted and can contain compatible typed models, JSON values, plain containers and nested collections.

| API | Contract |
| --- | --- |
| `size() -> int`, `is_empty() -> bool`, `at(index)` | Ordered, zero-based inspection using valid indices. |
| `to_array() -> Array`, `map(callback) -> Array`, `for` | Shallow snapshot, mapped results or ordered iteration. |
| `append(value)`, `insert(index, value)`, `remove_at(index)`, `replace(index, value)`, `move(from, to)`, `reset(values)` | Bool success. Invalid writes retain current contents. A move destination is the final index. |
| `begin_update()`, `end_update()` | Nested structural batching, notifying once at the outer end when changed. |
| `structure_changed()`, `changed()` | Order/membership changes, and broader changes including observed item/deep model data, respectively. |

## Hydrate and serialize

Typed Gogo assignments can hydrate compatible Dictionaries and Arrays into code-only data models or collections. Missing keys keep authored or native defaults. Unknown fields, cycles, incompatible values and nonfinite data reject with the field/index path. The previous value remains available after a rejected replacement. Class-wide models and collections offer `to_data()` for plain Dictionaries/Arrays. Reflective setters and ordinary `.gd` code retain native behavior. For an explicit native boundary use the reviewed typed-data contract in [Source revision](#source-revision).
