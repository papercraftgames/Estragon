# Independent geometry and application space — LAYOUT-02A

On 2D participants, `x` and `y` default to `"auto"`. Each auto coordinate belongs to layout. An explicit number, including zero, or Length string authors only that coordinate. Removing an owned GGX coordinate restores auto. Width and height independently retain explicit/auto sizing, min/max and eligible real allocations. The former `absolute` Bool and additive child offsets are removed; [#204 evidence](evidence/LAYOUT02_ABSOLUTE.md) records the superseded API.

```gogo
<Box width="400px" height="300px">
    <Rect x="20px" y="40px" width="100px" height="60px" />
    <Rect x="80px" y="60px" width="100px" height="60px" />
</Box>
<VBox gap="10px">
    <Button text="First" />
    <Button x="100px" text="Own X, flowing Y" />
    <Button text="Third" />
</VBox>
```

Use normal explicit lexical preloads for these native classes. Generic Box and Entry2D default to `direction="none"`: children overlap, with independent per-axis alignment and natural maxima. Local authored coordinates contribute independent intrinsic bounds on their axis; only application-positioned (`@`) coordinates opt that axis out. Gap, center, wrapping and main-axis distribution are inactive in none mode; per-axis start/center/end/stretch applies to auto coordinates. HBox, VBox and Grid retain deliberate defaults. Existing directional examples explicitly request row or column.

In a Stack, only auto main coordinates occupy flow slots, gaps and growth budgets. An authored cross coordinate preserves the main slot and siblings. Its local bounds contribute by maximum to the container's natural cross extent, separately from flow sizing. A detached main item with auto cross can align/stretch against the final cross content. Wrap applies the same rules in either direction: explicit cross coordinates do not inflate line height, and detached main coordinates invent no line. Grid reserves a cell while either coordinate is auto. Partial items can receive real cell allocations for auto sizes independently of coordinate authority. Fully authored coordinates reserve no cell or implicit track and reject cell placement metadata.

Local coordinates use the immediate logical parent's final content origin after padding, border and reserved scrollbar gutters, plus leading margin once. They override the corresponding slot coordinate. On that positioned axis, local coordinate and dimension percentages use final parent content; on auto axes, dimensions retain the [L12 flow budget](PARENT_PERCENTAGES.md). No individual Grid cell becomes a percentage reference. Grow on an authored Stack/Wrap main coordinate rejects because no real main slot exists. Fully positioned children reject stretch allocation requests; mixed items retain eligible main growth/cross or Grid allocations. Grow has no directional meaning in none mode and is inactive. Natural auto parents measure contributing axes first; positioned axes resolve from that final content without feeding it back. Local positioned content can determine an auto extent without any flow slot. Application-positioned axes alone remain excluded by virtue of placement.

## Application reference

A single leading `@` in an existing [Length](LENGTHS.md) string selects application space: `"@20px"`, `"@50%"`, `"@-2.5in"`, `"@1e2px"`, `"@10vw"`. The nearest independent 2D Entry's unpadded allocated border-box is the application. Nested Entries and SubViewports have independent scopes. An Entry's own eligible lengths retain its visible Viewport reference, avoiding root cycles.

`@%` measures against application width/height. Fixed and physical units keep their conversions; viewport units always measure the native visible Viewport. For scalar dimensions, min/max, margins, padding, borders, radii, gaps, scrollbar thickness and eligible fixed/percentage Grid tracks, `@` selects a measurement reference, never a coordinate or flow mode. It does not inverse-scale dimensions or create screen-space bounding boxes. Exact authored types/strings remain separate from resolved values.

For app-relative percentages on content-derived app axes, contributing lengths use deterministic unavailable-reference zero with a diagnostic. Noncontributing application-positioned branches can resolve from the final measured app extent. Local positioning or scalar `@` dimensions/margins alone do not unlock this reference. They cannot grow that extent cyclically.

```gogo
<Box x="@20px" y="auto" width="@50%" height="100px" />
<Box x="auto" y="@10vh" width="30%" height="auto" />
```

Both app coordinates use actual native affine conversion. Mixed coordinates solve one application constraint while preserving the other local/layout coordinate. Rotation, scale and native parentage remain Godot-owned. Singular transforms or nonunique mixed constraints retain the previous usable native placement, diagnose once and recover on a valid transform event. App placement uses existing coordinators and queues, without per-frame polling.

Local positioned axes scroll normally and contribute positive overflow. App-positioned axes compensate ancestor scrolling/movement and do not feed compensated translation into scroll ranges; the remaining local axis still contributes normally. Positional application lengths select the [bounded native presentation policy](#application-clip-boundaries--layout-02d-262).

## Scope, transactions and persistence

Participating geometry requires a contiguous immediate 2D participant chain to an Entry, including retained transparent Gogo forwarding. It does not adopt free/physics actors, foreign Control trees or Node3D, cross Viewports or search across native boundaries. Independent Entry root transforms remain native. Bounded Native2D and borrowed projections retain their existing explicit authority contracts.

GGX validates final geometry, direction, placement, sizes and native translation conflicts before committing, independently of attribute order. Authored participating x/y conflict with authored position/global_position/transform/global_transform and top_level. Native setters diagnose invalid known scopes; outside-tree construction and incomplete editor fragments preserve authored storage until a containing scope exists. Native Godot transform methods remain native; subsequent layout restores participating translation.

Reactive auto/local/app changes retain keyed Nodes, focus, caret and subscriptions. Native Inspector history and packed scenes distinguish numeric zero from auto and preserve exact app strings. Generated managed children have no persisted owner. Source maps and diagnostics point to authored attributes/spread keys.

Open [Geometry.tscn](../examples/geometry/Geometry.tscn) for neutral overlap, partial Stack/Wrap/Grid, retained input, reactive auto reset, resized panels, scroll and mixed/application HUD examples. [Testing](TESTING.md) documents the isolated paired Linux acceptance. Text wrapping, external GogoDemo, 3D positioning redesign and publication are outside this slice.

## Independent edge anchors — LAYOUT-02B

`left`, `right`, `top` and `bottom` are independent 2D Length properties, defaulting to `"auto"`. Numbers (including zero), signed unit strings and `@` use the same parser and references as x/y. Each field retains its exact authored type/string; removing an owned GGX field restores auto. Edges never overwrite another authored field.

```gogo
<Button right="20px" top="12px" text={self.label} />
<Text left="16px" bottom="16px" text={self.status} />
<Box left="20px" right="20px" top="80px" bottom="20px" />
<Button right="@20px" bottom="@10%" text="Help" />
```

An active left or x authors horizontal start; top or y authors vertical start. A right/bottom authors that axis even without a start. The other axis remains independent. One edge keeps ordinary intrinsic/explicit size and real eligible allocations. Both opposing edges require auto size and allocate the remaining extent before descendant percentages/dependent measurement. Width/height authored strings are never treated as resolved sizes.

Let O be final immediate content origin, P final content extent, L/R start/end distances, M0/M1 outer margins, and S final constrained border-box size. Start-only position is O+L+M0. End-only position is O+P−R−M1−S. A pair allocates max(0,P−L−R−M0−M1), then applies min/max/native floors, and positions at O+L+M0. If size constraints prevent satisfying both edges, start remains fixed and the far edge honestly overflows or falls short. End-only always pins the actual constrained trailing edge. Negative ends extend beyond the container. Insets/gutters and margins count once, and local end percentages reference final immediate content, never scrollable extent, a Grid cell or a gap-reduced budget.

For content350 at origin25, right20, width80 and trailing margin5, X=270; width120 moves X to230, preserving outer trailing355. With left10/right20, margins5/5 and auto width, X=40 and width310. The same formulas transpose to top/bottom. Local positioned axes contribute their independent required bounds to auto parents; application-positioned axes remain excluded. An empty local pair contributes its independently resolvable anchors and margins. Pair allocation is a descendant reference, not an intrinsic grow basis.

Whole desired geometry rejects x+left or y+top even when equal; opposing edges with explicit size; opposing edges in different reference spaces; competing explicit growth/stretch allocation; fully detached Grid cell metadata; native translation/top_level conflicts; unsupported contexts. x+right and y+bottom are valid pairs. Simultaneously clearing size or changing aliases succeeds irrespective of attribute order. Clearing only one edge releases only its constraint. Native setters/Inspector use the same checks, while unattached reusable fragments preserve valid authored storage until their scope is known.

Application edges use the nearest Entry's unpadded border-box. Single app ends pin logical layout corners: horizontal trailing means allocated top-right projected into app X; vertical trailing means allocated bottom-left projected into app Y. They do not pin rotated painted bounds or include the child's own scale/rotation in layout size. With containing affine A, app right constrains `(A * local_origin).x + A.x.x * actual_width = app_width − right − trailing_margin`; bottom uses A.y.y and height. The existing both/mixed-axis native solver determines translation. For app400, containing X100/scale2, child width60/right@20 gives local X80. Movement, scroll and intrinsic size changes preserve the requested edge.

Paired app edges support **positive axis-aligned containing bases on each paired axis**: the app distance is divided by the corresponding native basis scale to allocate logical size. Rotated/sheared, reversed, singular or nonunique paired constraints reject and retain prior usable native geometry, then recover on valid native events. Single app end constraints support nonsingular rotated/scaled containing frames, including mixed local/auto other axes when the existing affine equation has a unique solution. Scalar width/height Lengths retain their ordinary non-inverse-scaled semantics. No AABB or general rotated constraint solver is introduced.

Edges use the same retained Stack/Wrap/Grid participation, transparent Gogo forwarding, bounded borrowed projection and weak application registrations. The same [application clip rules](#application-clip-boundaries--layout-02d-262) govern edges, with native GUI focus and scene ownership. Local ends scroll normally; app axes compensate without feeding scroll ranges. Independent Entry roots, plain native Nodes/Controls, physics-owned actors and 3D have no edge-anchor API; bounded Native2D wrappers retain child physics authority. Entry-root x/y remain unchanged.

Open [Edges.tscn](../examples/edges/Edges.tscn) for dynamic intrinsic right/top, left/bottom, paired fill with a retained native Input, transparent bottom/right, mixed scrolling, application right/bottom, reactive resize and auto reset.


## Intrinsic containment of local geometry — LAYOUT-02C #241

This supersedes LAYOUT-02A/B's blanket positioned-axis exclusion for **every compatible 2D policy**. Flow participation and intrinsic containment are separate. Neutral Box/Entry use maximum required local extents. HBox/VBox, explicit row/column Box, Wrap and Grid retain their existing flow/line/track measure, then take its maximum with local positioned bounds before adding their own border/padding once. Bounds do not create sequential slots, gaps, Wrap lines, Grid cells/tracks or track growth. Ordinary sibling placements and partial-item participation remain unchanged. Explicit dimensions and independently assigned parent allocations still win, subject to existing min/max/native floors.

For each axis, let S be independently measured constrained natural border-box extent (or actual explicit size), and M0/M1 its outer margins. An independently definite cell can constrain S before dependent cross measurement; parent-derived fr/stretch/paired allocation is never a new intrinsic floor. The local contribution is:

| Coordinate authority | Required extent |
| --- | --- |
| Auto | S+M0+M1 through existing flow/neutral sizing |
| Start only (x/left or y/top) | max(0,start+M0+S+M1) |
| End only (right/bottom) | max(0,M0+S+M1+end) |
| Both edges | max(0,start+M0+S+M1+end) |
| Application-positioned axis | Excluded on that axis; other axes retain their own rules |

Only authored edges enter the formula: the stored auto sentinel is not a negative inset. Multiple children contribute maxima, not summed overlays. Negative leading overflow keeps the origin fixed. Measurements use logical layout extents, not scaled/rotated painted bounds. Scroll viewport/gutter/clipping authority remains unchanged.

Without margins/insets, offset100/50 plus80×30 gives180×80; right20/bottom10 plus natural80×30 gives100×40; left10/right20/top5/bottom15 around independent80×30 descendants gives110×50. An HBox with ordinary80×30 plus an x200,40×20 child measures240×30 without a second horizontal slot; ordinary flow already requiring300 remains300. Transpose for VBox. A VBox child at x100,width80 contributes180 to width while retaining its vertical slot; x@100 removes only that width contribution. Wrap/Grid additionally contain local bounds while preserving their line/track sizes and reservations.

Independent natural content and anchors are captured before final parent-dependent references. Fixed, physical, viewport and independently resolvable references contribute normally. An unavailable percentage resolves using the existing zero/diagnostic contract. Local percentages and paired allocations resolve against resulting final content once, preserving explicit overflow; they are not fed back into another intrinsic equation. For example, x150% with independent width80 can leave an auto parent80 wide and place the child at120. A previous stretched allocation is discarded when sizing becomes auto again. There is no iterative solver, new grammar, public flag or scheduler.

The [Edges gallery](../examples/edges/Edges.gogo) includes Natural: width100%, omitted height, an intrinsically sized right/bottom Button and a four-edge Box containing80×30 content. It naturally measures50 high; removing content reduces it to40, switching only the Button's bottom to @ reduces it to20, and restoring local content restores50 while retaining native identity/focus. Existing changed-source layout invalidation handles growth, shrink, hide/removal, offsets/edges/margins, constraints and transparent Gogo roots.

## Application clip boundaries — LAYOUT-02D #262

An explicit positional `@` on `x`, `y`, `left`, `right`, `top` or `bottom` lets a managed visual subtree escape intervening Estragon scroll and `clip_content` rectangles. The nearest independent Entry2D is both the application coordinate reference and the escape boundary. The Entry's own clip and outer native clips, CanvasLayer, Viewport and Window remain active. Ordinary local positions, including numeric zero, retain their immediate logical parent's content rectangle and existing clips. Scalar `@` lengths continue to select measurement references.

```gogo
<Box vertical_scroll width="400px" height="240px" padding="20px">
    <Box width="100%">
        <Button right="20px" bottom="20px">Scrolls with content</Button>
        <Button right="@20px" top="@20px">Application help</Button>
        <Button right="@20px" y="auto">Application X, flowing Y</Button>
    </Box>
</Box>
```

Clipping applies to the whole visual subtree. A single app axis can move a whole Button or form out of a clipped parent. Its local or auto axis still follows logical layout and scroll, and contributes its usual intrinsic extent and positive overflow. The existing affine solver preserves app anchors under movement, scale, rotation and resize. An escaped subtree's own clip continues to apply to its local descendants. Another positional `@` can escape that clip within the same Entry, or target a nearer independent Entry if one owns the descendant.

Managed output retains logical layout ancestry, sibling order, keyed identity and bindings. Its nearest Entry supplies a private native presentation host only while an intervening clip is active. Logical ancestor visibility still applies, including a responsive Grid area that is omitted. Returning to local or auto authority restores regular attachment. Compatible native focus and LineEdit caret/selection can survive attachment changes when the geometry remains eligible. Hiding or freeing the logical branch drops its hit targets and releases capture. Use `get_layout_child()` or GGX references to look up transient managed output by logical name.

At equal native Z, the Entry draws and picks its presented branches after ordinary content. Entry-owned scrollbar chrome remains outside the Entry viewport and above its content. Peers use their effective branch Z and then logical sibling order. Controls inside presented branches use native GUI picking. An escaped Estragon Button uses its existing native focus endpoint for GUI picking and its Entry's existing pointer capture. An empty host has no hit surface. Explicit native CanvasItem Z affects drawing, including within foreign Controls, and Godot retains its native tree-order GUI rules for those Controls.

The host can move transient managed Node2D subtrees in one canvas. Authored scene and borrowed parents/owners, foreign Controls or opaque masks across the relocation path, and physics, 3D or Viewport-owned descendants that cannot be moved safely stay under their native boundaries. A bounded diagnostic identifies the unsupported escape while retaining native placement authority and the authored geometry. Imperative changes to native canvas appearance without a native notification are picked up on the next relevant layout or presentation refresh. [Paired native evidence](evidence/LAYOUT02D_CLIP_ESCAPE.md)
