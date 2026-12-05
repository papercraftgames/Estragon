---
section: api
slug: surfaces
order: 3
title: Surfaces and scrolling
description: Author local paint, clipping and native scroll gutters on 2D participants.
sources: [docs/STYLING.md, docs/SCROLLING.md, docs/LENGTHS.md, docs/ABSOLUTE_POSITIONING.md, addons/estragon/runtime/node/component_2d.gd, addons/estragon/runtime/node/rect.gd, addons/estragon/runtime/node/internal/visual_style_2d.gd, addons/estragon/runtime/node/internal/scrollbar_style.gd, examples/scrollbars/Scrollbars.gogo, examples/scrollbars/Scrollbars.tscn, examples/styling/WidgetGallery.gogo, examples/styling/WidgetGallery.tscn]
snippets:
  - {"id":"scrollbar-skin","title":"Style inside gutters on a scrollable Box","note":"This subtree needs the component aliases and thickness/draft fields from Scrollbars.gogo. Use the full scene to exercise native scrolling.","path":"examples/scrollbars/Scrollbars.gogo","from":23,"to":27,"sha256":"fd88e775d57425acf681df14e68885c3f8c1ab0a0562d6299c873271511bb268","lang":"gogo"}
---

## Local surface properties

These properties are inherited from `EstragonComponent2D` (`runtime/node/component_2d.gd`). Use the actual widget class or its ordinary Script alias. Colors accept finite native Color or validated hex (`#rgb`, `#rgba`, `#rrggbb`, `#rrggbbaa`) and `"transparent"`. Configure styles per instance. Native CanvasItem modulation remains available.

| Property | Type and default |
| --- | --- |
| `background_color`, `border_color` | Color or String, default `"transparent"` on the base participant. Some controls supply a local default. |
| `border_width` | Nonnegative Length, `0.0`. Four `border_*_width` overrides default to `"auto"`, which uses the shorthand. |
| `padding` | Nonnegative Length, `0.0` on the base. `padding_top/right/bottom/left` default to `"auto"`. |
| `background_texture`, `background_texture_mode` | Texture2D or null. The mode is a String, `stretch` (default) or `tile`. |
| `corner_radius` | Nonnegative Length, `0.0`. `corner_radius_top_left`, `top_right`, `bottom_right` and `bottom_left` with the same prefix default to `"auto"`. |

`EstragonRect` (`runtime/node/rect.gd`, for example alias `Rect`) defaults to a white fill. Its native `fill: Color` view stays synchronized with canonical `background_color`. Declare one surface value per desired Rect. Radii affect owner paint while child clips remain rectangular. Insets consume the arranged border-box area and are applied once.

## Clipping and scrolling

| Property | Type and default |
| --- | --- |
| `clip_content`, `horizontal_scroll`, `vertical_scroll` | Bool `false` on each axis/flag. |
| `scroll_offset` | Vector2, `Vector2.ZERO`. Runtime offset clamps to the available range. |
| `scroll_range`, `content_extent` | Read-only Vector2 values with resolved logical extents. |
| `scrollbar_size` | Shared nonnegative Length, `12`. |
| `vertical_scrollbar_width`, `horizontal_scrollbar_height` | Nonnegative Length, `"auto"` follows the shared value. |
| `scrollbar_style` | Dictionary `{}`. Optional `vertical` and `horizontal` nested overrides select local skins. |

Use shared `track_color`, `thumb_color`, `thumb_hover_color`, `thumb_pressed_color` and `corner_color` for local chrome. Track/thumb border colors default to transparent. Track/thumb corner radius and border width accept nonnegative Lengths and default to zero. The matching `track_stylebox`, `thumb_stylebox`, `thumb_hover_stylebox` and `thumb_pressed_stylebox` options accept native StyleBox resources. See the pinned scrolling contract for complete skin defaults.

Enabled flags reserve stable right/bottom gutters inside the border even when bars hide. Tracks sit outside padding. A zero thickness leaves scoped wheel/programmatic scrolling available. Child percentages use the remaining viewport budget. Set a bounded allocation where a scrollbar needs a finite viewport.

Focus and scrolling use actual native clips and scroll ancestry. Fully clipped controls lose eligibility. Positional application-relative lengths can escape a supported intermediate Estragon clip, bounded by their independent Entry and outer native clips. Radius does not change the clip shape and scrolling does not virtualize mounted children. Use inherited `layout_applied(size)` for arrangement results.
