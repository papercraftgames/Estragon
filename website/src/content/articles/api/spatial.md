---
section: api
slug: spatial
order: 8
title: Entries and adapters
description: Reference for native layout lifetime, spatial lengths and bounded native geometry providers.
sources: [docs/NODE_RUNTIME.md, docs/LENGTHS.md, docs/NODE_UI.md, addons/estragon/runtime/node/estragon_2d.gd, addons/estragon/runtime/node/estragon_3d.gd, addons/estragon/runtime/node/component_2d.gd, addons/estragon/runtime/node/component_3d.gd, addons/estragon/runtime/node/native_2d.gd, addons/estragon/runtime/node/native_3d.gd, examples/ggx/ThreeD.gogo, examples/ggx/ThreeD.tscn]
snippets:
  - {"id":"native-adapters","title":"Mount two real MeshInstance3D children","note":"These adapters live in the independent 3D entry from ThreeD.gogo. The source file supplies aliases and the mesh helper.","path":"examples/ggx/ThreeD.gogo","from":9,"to":14,"sha256":"f584ce1c4ec67ae8c9949ffdaa9ab62d20284305686eada0c20e9039a1927bf0","lang":"gogo"}
---

## Entry and participant classes

| Registered class | Addon Script and behavior |
| --- | --- |
| `Estragon2D` | `runtime/node/estragon_2d.gd`. Independent 2D entry. |
| `Estragon3D` | `runtime/node/estragon_3d.gd`. Independent 3D entry. |
| `EstragonComponent2D` | `runtime/node/component_2d.gd`. Basic 2D participant. |
| `EstragonComponent3D` | `runtime/node/component_3d.gd`. Basic 3D participant. |

These names are real Godot class names. Preload the Script for aliases such as `Entry`. An independent entry establishes a layout scope and retains its authored native transform. Only eligible contiguous same-dimensional participants join it. A plain Node breaks scope. Introduce an explicit entry beneath the boundary.

3D participants have `width`, `height`, `depth` (Length, `"auto"`), `x`, `y`, `z` (Length offsets, `0.0`), and `gap` (Length, `0.0`). Shape is a bounded row along X with native local Y/Z extents. `center: bool = false`, `grow: float = 0.0`, and integer `stretch` (0 Natural, 1 Stretch) provide row allocation controls. Numbers, unitless numeric strings, and pixel/physical/viewport lengths convert using each participant’s positive finite `pixels_per_unit: float = 100.0`. Native translations and measured bounds stay in Godot world units. Percentages require a containing allocation. The 2D application prefix, edge anchors, Grid and wrap have no 3D equivalent in this API.

## Layout lifecycle

| API | Contract |
| --- | --- |
| `layout_size`, `layout_applied(size)` | Resolved arrangement and native notification. Vector2 or Vector3 according to dimension. |
| `set_extent(value) -> Error` | Set all dimensions atomically using the appropriate Vector2/Vector3. Invalid dimensions return `ERR_INVALID_PARAMETER`. |
| `invalidate_layout()` | Request scoped remeasurement. |
| `get_layout_root() -> Node` | Active independent entry or null. |
| `get_layout_stats() -> Dictionary` | Diagnostic snapshot with activity and measure, arrange and flush counters. |

Use Godot's ordinary scene lifecycle and `add_child()`, `remove_child()`, and `queue_free()`. Layout controls eligible participant translation and computed allocation, with Godot still owning normal transforms, rendering, physics and scene ownership.

## Native bounds adapters

`EstragonNative2D` (`runtime/node/native_2d.gd)) measures one eligible direct Polygon2D, and `EstragonNative3D` (`runtime/node/native_3d.gd)) measures one eligible direct MeshInstance3D. Their host supplies normalized measured bounds to the parent and keeps the actual visual's native transform and properties. Explicit allocation does not resize the underlying geometry.

`observe_native: bool = false` enables supported resource/transform notifications. Use `invalidate_native()` after changes beyond those observation hooks. `get_native_bounds()` returns Rect2 or AABB, and `get_native_bounds_status() -> Error` gives the validation result. Generic native Nodes have no universal measured bounds. Authored native Controls have a separate bounded 2D participation path through their combined minimum size. Their Containers retain authority over their internal descendants.
