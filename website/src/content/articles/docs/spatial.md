---
section: docs
slug: spatial
order: 8
title: 3D and native Nodes
description: Use bounded spatial layout and native adapters where Godot owns the scene.
sources: [docs/NODE_RUNTIME.md, docs/NODE_UI.md, docs/LENGTHS.md, examples/ggx/ThreeD.gogo, examples/ggx/ThreeD.tscn, addons/estragon/runtime/node/native_3d.gd]
snippets:
  - {"id":"spatial-view","title":"A 3D entry with native geometry","note":"This is the view method from ThreeD.gogo. The full scene supplies the aliases and base-script mesh and state helpers.","path":"examples/ggx/ThreeD.gogo","from":7,"to":21,"sha256":"821e67421b655e44db068767fc7e611926ec8b20e1f247ff73576243a7b8f43b","lang":"gogo"}
---

## Enter a 3D layout scope

Use `Estragon3D` as an explicit native entry and `EstragonComponent3D` as a layout-only Node3D participant. Native translations, rotation, scale, physics and rendering stay with Godot. Declarative dimensions and offsets use the shared length syntax. Set `pixels_per_unit` on each participant that needs a scale other than 100 logical pixels per world unit.

## Include native geometry

Use `EstragonNative3D` around a supported direct MeshInstance3D, or `EstragonNative2D` around a supported direct Polygon2D. These adapters measure eligible bounds and arrange their host while preserving the authored visual and its transform. Use a separate explicit entry when layout needs to resume below a plain Node boundary.

## Scope of support

3D shares the bounded layout core and supports real native hierarchy composition. Native 2D wrapping, Grid, UI widgets and surface painting have no universal 3D equivalent. Use explicit 3D dimensions where a parent cannot derive a containing reference. The [entries and adapters API](/api/spatial/) lists scale, bounds and invalidation behavior.
