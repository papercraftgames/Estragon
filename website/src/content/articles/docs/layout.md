---
section: docs
slug: layout
order: 4
title: Layout and responsive views
description: Size native components and compose stacks, wraps, grids and lexical presets.
sources: [docs/NODE_UI.md, docs/LENGTHS.md, docs/PARENT_PERCENTAGES.md, docs/LAYOUT_DECLARATIONS.md, docs/RESPONSIVE_LAYOUT.md, docs/ABSOLUTE_POSITIONING.md, docs/SCROLLING.md, examples/layouts/Layouts.gogo, examples/layouts/Layouts.tscn]
snippets:
  - {"id":"grid-presets","title":"Lexical Side and App presets","note":"These declarations are taken from the layout gallery. The full host supplies the Header import, bindable defaults and the use site that mounts the view.","path":"examples/layouts/Layouts.gogo","from":23,"to":35,"sha256":"bcaf98a9b38bf8dd56f2141185ad8f1a7b6d32a66d2e42b4ef17c67afd41ea32","lang":"gogo"}
---

## Start with an entry

Use `Estragon2D` as an independent 2D layout entry. In a viewport-root view, `width="100%"` and `height="100%"` fill the visible viewport reference. Use `EstragonHBox` for a row and `EstragonVBox` for a column. A neutral `EstragonBox` can lay out children at their independent positions or be configured as a stack. A plain Godot Node boundary breaks the layout scope. Nest an explicit entry to resume layout beneath it.

## Choose sizes and placement

Express widths, gaps and insets as logical pixels or supported String lengths. Percent dimensions normally use the immediate parent's track, stack or content budget. Use `auto` for intrinsic size or cell stretch according to the parent's rules. Use `grow` to distribute positive free room by weight, and cross-axis stretch/alignment to fill eligible allocations. Margins sit outside the border box, and padding and borders consume room inside it.

Set `x`/`y` or one or both matching edges to opt out of flow on just that axis. A paired edge derives an otherwise automatic dimension. Use the `@` length prefix for eligible application-relative coordinates inside an independent 2D entry. See [lengths and geometry](/api/layout/#lengths-and-geometry) for the reference budgets and boundaries.

## Reflow from available space

Turn on `wrap` for bounded row or column stacks. Grid tracks can use fixed lengths, `auto` and fractional weights. Use named areas or explicit cell placement for independent identities. A responsive Grid chooses among named-area recipes from an independently allocated content width or height. For a cyclic or intrinsic breakpoint axis, the base recipe applies.

Use `layout const` or `layout var` when a Grid and its area defaults should recur. Each source row defines a matrix row and repeated names mark rectangular spans. Build views by using the declared names in GGX. A declaration by itself mounts no Nodes. See [responsive Grid and presets](/api/layout/#grid-and-presets).

## Scroll content

Enable horizontal or vertical scrolling on a 2D participant with a bounded allocation. The track occupies an inside gutter and the remaining content box determines child layout. Native input, clipping and focus follow the displayed scene. See [scroll and surfaces](/api/surfaces/).
