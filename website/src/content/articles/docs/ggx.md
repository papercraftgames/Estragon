---
section: docs
slug: ggx
order: 3
title: GGX composition
description: Resolve tags, author native properties and signals, and retain keyed children.
sources: [docs/GOGO_LANGUAGE.md, docs/BUTTON_IMPORTS.md, docs/COMPONENT_IDS.md, docs/SCENE_CHILDREN.md, addons/estragon/runtime/composition/element.gd, examples/counter/Counter.gogo, examples/counter/Counter.tscn]
snippets:
  - {"id":"counter-imports","title":"Counter imports and field","note":"This repository-relative import setup expects the generated Script under examples/counter/generated. The view and handlers are below.","path":"examples/counter/Counter.gogo","from":1,"to":9,"sha256":"3ac64bb245b0009dfbad06b544e44a8c30891bf35f12bf4cd4459bb1806a83c4","lang":"gogo"}
  - {"id":"counter-view","title":"Counter view","note":"This is the full build_view method. It uses the aliases and state above and the named handlers below. The native scene and remaining lifecycle code are linked in Source revision.","path":"examples/counter/Counter.gogo","from":16,"to":31,"sha256":"482059a30e12bf54ea9089927edbcc4b98eb1af849e4d7e8d83a818dff2758a2","lang":"gogo"}
  - {"id":"counter-handlers","title":"Counter event handlers","note":"The named methods update the host’s bindable count. The complete source also contains lifecycle and test helpers.","path":"examples/counter/Counter.gogo","from":33,"to":37,"sha256":"7fc2c557321c0abd71f5701bdbcc5616fff22114921218b82ca29b63218fd5dd","lang":"gogo"}
---

## Tags and imports

Use a registered class such as `EstragonButton`, or explicitly preload a Script and use its lexical alias. With an explicit `Button` alias to `button.gd`, `<Button>` creates that Estragon widget. Without the alias, it selects Godot's Button. Editor discovery can insert explicit imports for installed components and eligible project Gogo classes. Relative preloads resolve from the generated Script directory.

A zero-argument `build_view() -> Element` describes a component's native descendants. Import `Element` from `runtime/composition/element.gd`. Each tag must resolve to a constructible Node. Data models and resources are values. A successfully mounted view consists of ordinary Godot Nodes, with their native transforms, signals and input.

## Properties, children and events

Quote String literals and use braces for typed Gogo expressions. A bare attribute is shorthand for a known writable Bool. Body text is available on supported text/label owners. Set the text with one source, either its body or an explicit `text` attribute. Property and signal names must exist on their resolved target. Connect events with a named handler or Callable such as the Counter's `pressed={increment}`. The signal supplies the handler arguments.

Use ordered Dictionary spreads for known writable properties and named signals. Later values override earlier spread contributions per property. An omitted prior spread property returns to the applicable default. Direct duplicates and invalid values can reject the desired view.

Child expressions can produce Elements, ordered Arrays, null, or eligible scene-owned Node references. Use conditionals and mapping in ordinary Gogo. Stable unique sibling keys are Strings or ints, and compatible Nodes retain identity across moves. Use scene-owned borrowing only for matching authored native children, with the original scene ownership rules.

## Access mounted Nodes

A literal `id` declares a typed instance member on the Gogo host. Use it after `render_complete` and handle null when its description is inactive. For full rules on named IDs, retention and signal timing, see the [composition API](/api/composition/).
