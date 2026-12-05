---
section: examples
slug: spatial-adapters
order: 9
title: Arrange native 3D geometry
description: Place native meshes through bounded adapters and observe a Node boundary in the same scene.
sources: [examples/ggx/ThreeD.gogo, examples/ggx/ThreeD.tscn, examples/ggx/base.gd, examples/ggx/probe_3d.gd, docs/NODE_RUNTIME.md, docs/LENGTHS.md]
example: {"group":"layout","source":"examples/ggx/ThreeD.gogo","sourceSha256":"38729262296db8656e12a485fb791a96bd74009d1cb4e2a36fc450f77207eba5","scene":"examples/ggx/ThreeD.tscn","sceneSha256":"960d440466961af04474d29c633d491332914ecb0a82337918f4788b66cdf717","installed":"checkout","proof":{"report":"docs/evidence/E05_SCENE_COMPONENTS.md","revision":"3643d9e7665e66a42d1df1e400f3a9c59e63be72","engines":["Linux 4.0.4","Linux 4.7.0"],"qualification":"The earlier rendered scene and Play verification precede the explicit pixels_per_unit={1} settings that preserve its world-sized lengths in current source."},"capture":{"path":"docs/evidence/e05/4.7/ggx/c2-3d-initial.png","sha256":"f057ebd366e00aba10eeb838c000e81c0c78654888acf7d19d4b2ef686ff54a2","engine":"Linux 4.7.0","alt":"Two colored native box meshes in the Godot 3D gallery.","caption":"Initial frame from the earlier native GGX run at 3643d9e."}}
snippets:
  - {"id":"spatial-imports","title":"Preload the 3D Entry and adapter","note":"The checkout supplies the base Script, custom probe and explicit addon paths.","path":"examples/ggx/ThreeD.gogo","from":1,"to":5,"sha256":"883c71278795d7c71a7608fb9434e281a2a54888dbffeb28a4860cfc29e4b670","lang":"gogo"}
  - {"id":"spatial-view","title":"Compose mesh geometry inside the spatial scope","note":"This is the full view method. The base Script supplies the camera, light, mesh helper and Timer handler.","path":"examples/ggx/ThreeD.gogo","from":7,"to":21,"sha256":"821e67421b655e44db068767fc7e611926ec8b20e1f247ff73576243a7b8f43b","lang":"gogo"}
---

## Try it

Run the scene and focus the game. Press **Enter** to emit the native Timer signal.
The base script grows the first adapter's authored width by 0.5 at the demo's
scale, and the second mesh moves along the row. The meshes themselves retain
their native transforms and geometry. The ordinary Node boundary preserves a
separate native branch outside the layout chain.

## Read the code

- [The preloads](#spatial-imports) name the 3D Entry and bounded native adapter.
  `MeshInstance3D` and `Node3D` retain their native meanings.
- [The authored view](#spatial-view) supplies `pixels_per_unit={1}` where the
  gallery uses world-sized number literals. The framework default is 100 logical
  pixels per world unit. Native mesh geometry and transform values use Godot units.
- The same `timeout` handler as the 2D scene changes the width target. The
  bounded layout scope rearranges the adapter hosts, and Godot renders the meshes.

Compare with the [2D composition example](/examples/native-composition/) and
read the [entries and adapters API](/api/spatial/) for provider and scope limits.
