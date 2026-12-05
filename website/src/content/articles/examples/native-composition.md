---
section: examples
slug: native-composition
order: 2
title: Compose native nodes
description: Combine lexical Script aliases, a Godot Polygon2D and an ordinary Timer signal.
sources: [examples/ggx/TwoD.gogo, examples/ggx/TwoD.tscn, examples/ggx/base.gd, examples/ggx/probe_2d.gd, docs/GOGO_LANGUAGE.md, docs/NODE_RUNTIME.md]
example: {"group":"foundations","source":"examples/ggx/TwoD.gogo","sourceSha256":"8cb78806fafe186419a3ce7e32976c84857917c70a2162046a24b2dcd8108e45","scene":"examples/ggx/TwoD.tscn","sceneSha256":"d2d6abf9858f01f93c855cca96188a84a4d841cda20ee493456b006129aeb736","installed":"checkout","proof":{"report":"docs/evidence/E05_SCENE_COMPONENTS.md","revision":"3643d9e7665e66a42d1df1e400f3a9c59e63be72","engines":["Linux 4.0.4","Linux 4.7.0"],"qualification":"The earlier rendered scene and Play verification precede the explicit direction=\"row\" that preserves its original row layout in current source."},"capture":{"path":"docs/evidence/e05/4.7/ggx/c2-2d-initial.png","sha256":"e46c7e344b3ac2b2aa0a6f8ef40b91afa93b41051a85babaac2d1594941efa57","engine":"Linux 4.7.0","alt":"Two colored polygons and a custom native shape in the 2D Godot game.","caption":"Initial frame from the earlier native GGX run at 3643d9e."}}
snippets:
  - {"id":"node-imports","title":"Preload the 2D entry and adapter","note":"These paths use the repository-relative generated directory. The linked checkout supplies the base and custom Node Scripts.","path":"examples/ggx/TwoD.gogo","from":1,"to":5,"sha256":"0281b6fc1aa5bee464b62f4c4fa9ac79ea1538756f8b452e99bc27ee5bfe1d1c","lang":"gogo"}
  - {"id":"native-view","title":"Compose native visual Nodes and a Timer","note":"This view uses the aliases above. Geometry helpers, event handlers and resource setup come from the full example and its base Script.","path":"examples/ggx/TwoD.gogo","from":7,"to":19,"sha256":"2f191ed602311ad60140011b7365c5db2c829603ba1726c5c8e1b69d8553d556","lang":"gogo"}
---

## Try it

Focus the running game and press **Enter**. The shared base script emits the
native Timer's timeout signal. The first layout allocation grows and the second
colored shape moves along the row. The original native Polygon2D visuals remain
in the scene.

## Read the code

- [Explicit imports](#node-imports) resolve `Entry`, `Native` and `Custom` to
  their declared Scripts. `Polygon2D`, `Timer` and `Node2D` use native Godot classes.
- [The view](#native-view) places each polygon under a bounded native adapter.
  The adapter reports geometry while Godot owns the visual and its transform.
- `timeout={on_timeout}` connects the native signal to the named method in
  `base.gd`. In the scene's 2D mode it adds 25 to the first adapter's width.

See [GGX tag resolution](/docs/ggx/#tags-and-imports) and
[entries and adapters](/api/spatial/). Next, use [retained IDs and keys](/examples/keyed-components/).
