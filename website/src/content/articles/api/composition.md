---
section: api
slug: composition
order: 1
title: Composition and identity
description: Resolve GGX descriptions, native attributes, named components and retained children.
sources: [docs/GOGO_LANGUAGE.md, docs/CORE01_REACTIVITY.md, docs/COMPONENT_IDS.md, docs/SCENE_CHILDREN.md, docs/BUTTON_IMPORTS.md, addons/estragon/runtime/composition/element.gd, addons/estragon/runtime/composition/computation.gd, addons/estragon/compiler/validator.gd, addons/estragon/compiler/native/resolver.gd, examples/core_reactivity/Named.gogo, examples/core_reactivity/Named.tscn]
snippets:
  - {"id":"ready-signal","title":"Use a retained input after render_complete","note":"These methods use the ID declared later in Named.gogo. The scene supplies the typed Input and a native focus endpoint.","path":"examples/core_reactivity/Named.gogo","from":13,"to":19,"sha256":"6135b1c5846fc3a5695b5057711bb7260e03e44f46bb0bf4b7c73d8b3b7158a9","lang":"gogo"}
  - {"id":"keyed-row","title":"Combine a sibling key and a named member","note":"This helper omits the alias and list use site. The complete view maps the helper over items and reads the last retained ID.","path":"examples/core_reactivity/Named.gogo","from":34,"to":35,"sha256":"1e8eee506f177cf8d229b48180f60eafc760acadbe9e2357f534121b4113a3a1","lang":"gogo"}
---

## Element and build_view

Explicitly preload `runtime/composition/element.gd` as `Element` for the `build_view() -> Element` type annotation. GGX produces lightweight descriptions. A Node host's effective zero-argument `build_view()` supplies its managed view. Native validate/commit resolves writable properties, value types, callable signals and valid children before replacing an accepted view.

| Authoring form | Contract |
| --- | --- |
| Tag | Constructible native Node class, registered script class, ordinary preload alias, or an eligible resolved Gogo component/preset. |
| Attributes | Quoted String, typed brace expression, or bare known writable Bool set to true. A supported label can receive body text where an explicit text attribute is absent. |
| Events | Signal name plus named handler or Callable. Its arguments match the resolved native signal. Inline anonymous declarations are unsupported in event attributes. |
| Spreads | Ordered Dictionary contributions to writable fields and handlers. Later contributions win. Keys and named-component declarations must be explicit. |
| Children | Element, null, nested ordered Arrays, or eligible borrowed scene-owned Nodes. Real child attachment uses Godot hierarchy operations. |
| `key` | Optional sibling identity. An int or nonempty String, unique among its normalized siblings. Compatible matching preserves native identity across moves. |

## Named components

A quoted `id` such as `id="search_input"` introduces a typed member on the declaring Gogo instance. It starts null and publishes the real native Node after a successful own reconciliation. The same declaration repeated in a map selects the last current occurrence in normalized depth-first authored order. Removing all occurrences clears the field. Distinct declaration sites must use distinct names and avoid existing or inherited members. Named members observe native lifetime and do not transfer ownership of the mounted structure.

The native **`render_complete()`** signal fires once after each successful actual reconciliation of the host, including initial mount. A connection in `_ready()` can observe the initial completion. IDs, authored properties, handlers and bindings are ready at that point. Descendant Gogo hosts commit independently, and GPU frames and final layout can occur later.

## Reactivity and persistence

GGX functions observe getter reads in their execution. Ordinary render-time calls cache by explicit arguments. Make render calls repeatable and put writes in event handlers or lifecycle methods. Invalid desired output retains the previously accepted view. Godot packs the authored scene owners. Mounted Gogo output is transient and reconstructed on composition. Use the [scene-child contract](#source-revision) for existing authored Nodes.
