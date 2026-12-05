---
section: api
slug: layout
order: 2
title: Layout and lengths
description: Reference for 2D entries, sizing, flow, independent anchors, Grid and lexical presets.
sources: [docs/NODE_UI.md, docs/LENGTHS.md, docs/PARENT_PERCENTAGES.md, docs/RESPONSIVE_LAYOUT.md, docs/ABSOLUTE_POSITIONING.md, docs/LAYOUT_DECLARATIONS.md, addons/estragon/runtime/node/component_2d.gd, addons/estragon/runtime/node/estragon_2d.gd, addons/estragon/runtime/node/box.gd, addons/estragon/runtime/node/grid.gd, addons/estragon/runtime/node/hbox.gd, addons/estragon/runtime/node/vbox.gd, addons/estragon/runtime/node/spacer.gd, addons/estragon/runtime/node/internal/length.gd, examples/responsive/ResponsiveGallery.gogo, examples/responsive/ResponsiveGallery.tscn, examples/edges/Edges.gogo, examples/edges/Edges.tscn]
snippets:
  - {"id":"grid-example","title":"Named areas with live configuration","note":"The Grid excerpt needs the root Entry, explicit aliases and the grid_props model dictionary in ResponsiveGallery.gogo.","path":"examples/responsive/ResponsiveGallery.gogo","from":33,"to":40,"sha256":"c1a767b3a6fac7aebd7add910084ba0c7b4b2fc475b5d9041856624b31117813","lang":"gogo"}
  - {"id":"anchored-box","title":"Allocate a box by paired edges","note":"These lines omit the enclosing Box and component imports from Edges.gogo. The child Input reads the host caption.","path":"examples/edges/Edges.gogo","from":33,"to":35,"sha256":"3bcf0b7b69db17c751d3a7f0b56c4542f4dce19a84853b109b83aa1a6f1df9a1","lang":"gogo"}
  - {"id":"grid-recipe","title":"A breakpoint recipe with an optional area","note":"This excerpt comes from the existing native Recipes test. Its view allocates the Dashboard by grow and passes recipe as responsive. The full fixture supplies the enclosing Entry and native option state.","path":"tests/responsive/Recipes.gogo","from":8,"to":20,"sha256":"526ac4cf4125ff1b5fc81dff513f0eff34e6a8686b5c1da21cc84057125a3ab8","lang":"gogo"}
---

## Classes

All file names in this table are relative to `runtime/node/` inside the addon. Each registered name is available as a tag, and a preload may provide any ordinary alias.

| Registered class | Script and defaults |
| --- | --- |
| `EstragonComponent2D` | `component_2d.gd`, layout participant base. |
| `Estragon2D` | `estragon_2d.gd`, independent entry, with Box properties and neutral default direction. |
| `EstragonBox` | `box.gd`, `direction="none"` by default. Also takes `row` or `column`. |
| `EstragonHBox`, `EstragonVBox` | `hbox.gd`, `vbox.gd` for row and column presets. |
| `EstragonSpacer` | `spacer.gd`, empty, zero-natural participant. Use `grow` to request remaining space. |
| `EstragonGrid` | `grid.gd`, default `direction="grid"`. Row or column uses stack behavior and retains stored Grid configuration. |

## Lengths and geometry

A Length accepts a finite int/float in logical pixels or a validated String. Strings may use bare numbers, `px`, `%`, `vw`, `vh`, `vmin`, `vmax`, `in`, `cm`, `mm`, `q`, `pt`, or `pc`. An inch equals 96 logical pixels, a point equals 1/72 inch, and a pica equals 12 points. Viewport units use the visible native viewport. Font-relative units and `calc()` are unsupported. Getter values retain authored types and units.

| Properties | Type, defaults and reference |
| --- | --- |
| `width`, `height`, `max_width`, `max_height` | Length, `"auto"`. Dimensions are border-box. Max auto means unbounded. |
| `min_width`, `min_height` | Nonnegative Length, `0.0`. Native minima and authored minima can force overflow. |
| `x`, `y`, `left`, `right`, `top`, `bottom` | Signed Length or `"auto"` (default). Numeric zero authors a coordinate. Auto leaves that axis to layout. |
| `margin`, `padding`, `gap` | Length defaults `0.0`. Side insets override the shorthand when authored. Margins, padding and gaps are nonnegative. |
| `row_gap`, `column_gap` | Nonnegative Length, `"auto"` inherits `gap`. |

In flow, dimension percentages use the immediate parent's usable policy budget. A nonwrapping stack subtracts gaps on the main axis. Wrap uses the full content extent on both axes. Grid uses the total track budget after gaps. An independent Entry2D uses the visible Viewport. An independently placed axis uses final parent content, while the other axis keeps its normal policy reference. A cycle or unavailable reference uses the documented zero fallback with a diagnostic. Margins use their own containing references and can add overflow.

Local anchors start from the immediate parent's usable content box, including its scrollbar-adjusted insets. A start and end pair requires auto size and supplies the remaining span. `x` with `left` and `y` with `top` conflict. Explicit axes opt out of the corresponding placement slots. Local positioned bounds can still contribute to intrinsic containment. Fully positioned Grid items have no cell or cell placement metadata.

Prefix compatible lengths with `@` to use the nearest independent Entry2D as the application reference. Eligible positional attributes can also escape intermediate Estragon clips inside that Entry. Scalar `@` lengths change measurement reference only. Paired application edges require eligible positive axis-aligned bases. Native clips and Viewport boundaries remain authoritative.

## Stack and wrap

| Property | Type and default |
| --- | --- |
| `grow` | Nonnegative float, `0.0`. Weights positive free main-axis room. No automatic flex shrink. |
| `stretch` | int enum, Natural `0` (default) or Stretch `1`. Eligible cross-axis allocation. |
| `align_self` | String `"auto"` (default), `start`, `center`, `end`, `stretch`. |
| `horizontal_align`, `vertical_align` | String `start`, `center`, `end`, `stretch`, `space-between`, `space-around`, `space-evenly`. Defaults `start` on Box. Valid values depend on axis and mode. |
| `wrap`, `align_content` | Bool `false` and String `start` by default. Wrapped lines support start/center/end, the three space modes, and stretch. |
| `center` | Bool `false`. Centers the participating row/column in eligible configurations. Prefer explicit physical alignment for new 2D layouts. |

Main-axis distribution applies to flowing children, cross stretch to an eligible auto cross allocation. Neutral Box uses per-axis start/center/end/stretch and independent natural maxima. Positive bounded space is required for practical wrapping.

## Grid and presets

Grid properties `columns`/`rows` default to null (one implicit column and implicit auto rows). Supply a positive track count or a track array using fixed lengths, `auto`, or `fr` weights. `areas: Array` defaults to `[]`. `template: String` defaults to empty and accepts the compact matrix syntax. Use one structured or compact definition at a time. Child `area`, `column`, `row`, `column_span`, `row_span` are GGX placement inputs. Numeric coordinates are zero based. An explicit span is a positive int and defaults to one. The matrix and placements must fit and stay nonoverlapping.

`responsive: Dictionary = {}` selects variants on `axis` (`width` by default, or `height`). `variants` contain increasing nonnegative numeric `min` thresholds and alternate `template` strings. The last matching threshold wins using the independently allocated post-inset, post-gutter content axis. `optional_areas` can disappear in alternate layouts while retaining their compatible native Nodes. Required areas must exist in every variant, and an intrinsic breakpoint axis keeps the base recipe.

`layout const` and `layout var` declare lexical Grid and area presets. Repeated area names form rectangular spans. An eligible existing component can be the base. Use-site props override defaults, subject to the same native validators. `export layout` at module scope exposes bindings as typed host instance properties for cross-file composition. The [layout guide](/docs/layout/) includes a real declaration excerpt.

## Layout results

`layout_size: Vector2` is resolved output. `layout_applied(size: Vector2)` reports an arrangement. `get_content_rect()` returns local content geometry. See [entries and adapters](/api/spatial/) for the common native layout lifecycle.
