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

Use normal explicit lexical preloads for these native classes. Generic Box and Entry2D default to `direction="none"`: children overlap, with independent per-axis alignment and natural maxima. An explicitly positioned axis does not contribute a natural floor. Gap, center, wrapping and main-axis distribution are inactive in none mode; per-axis start/center/end/stretch applies to auto coordinates. HBox, VBox and Grid retain deliberate defaults. Existing directional examples explicitly request row or column.

In a Stack, only auto main coordinates occupy flow slots, gaps and growth budgets. An authored cross coordinate preserves the main slot and siblings, while excluding that axis's natural contribution. A detached main item with auto cross can align/stretch against the final cross content. Wrap applies the same rules in either direction: explicit cross coordinates do not inflate line height, and detached main coordinates invent no line. Grid reserves a cell while either coordinate is auto. Partial items can receive real cell allocations for auto sizes independently of coordinate authority. Fully authored coordinates reserve no cell or implicit track and reject cell placement metadata.

Local coordinates use the immediate logical parent's final content origin after padding, border and reserved scrollbar gutters, plus leading margin once. They override the corresponding slot coordinate. On that positioned axis, local coordinate and dimension percentages use final parent content; on auto axes, dimensions retain the [L12 flow budget](PARENT_PERCENTAGES.md). No individual Grid cell becomes a percentage reference. Grow on an authored Stack/Wrap main coordinate rejects because no real main slot exists. Fully positioned children reject stretch allocation requests; mixed items retain eligible main growth/cross or Grid allocations. Grow has no directional meaning in none mode and is inactive. Natural auto parents measure contributing axes first; positioned axes resolve from that final content without feeding it back. All-positioned auto axes have zero content extent.

## Application reference

A single leading `@` in an existing [Length](LENGTHS.md) string selects application space: `"@20px"`, `"@50%"`, `"@-2.5in"`, `"@1e2px"`, `"@10vw"`. The nearest independent 2D Entry's unpadded allocated border-box is the application. Nested Entries and SubViewports have independent scopes. An Entry's own eligible lengths retain its visible Viewport reference, avoiding root cycles.

`@%` measures against application width/height. Fixed and physical units keep their conversions; viewport units always measure the native visible Viewport. For scalar dimensions, min/max, margins, padding, borders, radii, gaps, scrollbar thickness and eligible fixed/percentage Grid tracks, `@` selects a measurement reference, never a coordinate or flow mode. It does not inverse-scale dimensions or create screen-space bounding boxes. Exact authored types/strings remain separate from resolved values.

For app-relative percentages on content-derived app axes, contributing lengths use deterministic unavailable-reference zero with a diagnostic. Noncontributing positioned branches can resolve from the final measured app extent. They cannot grow that extent cyclically.

```gogo
<Box x="@20px" y="auto" width="@50%" height="100px" />
<Box x="auto" y="@10vh" width="30%" height="auto" />
```

Both app coordinates use actual native affine conversion. Mixed coordinates solve one application constraint while preserving the other local/layout coordinate. Rotation, scale and native parentage remain Godot-owned. Singular transforms or nonunique mixed constraints retain the previous usable native placement, diagnose once and recover on a valid transform event. App placement uses existing coordinators and queues, without per-frame polling.

Local positioned axes scroll normally and contribute positive overflow. App-positioned axes compensate ancestor scrolling/movement and do not feed compensated translation into scroll ranges; the remaining local axis still contributes normally. Application space preserves ancestor clipping, native z/tree/CanvasLayer order, GUI first refusal and focus scope. Put an unclipped HUD beside the scroller under the Entry. There are no portals or extra input paths.

## Scope, transactions and persistence

Participating geometry requires a contiguous immediate 2D participant chain to an Entry, including retained transparent Gogo forwarding. It does not adopt free/physics actors, foreign Control trees or Node3D, cross Viewports or search across native boundaries. Independent Entry root transforms remain native. Bounded Native2D and borrowed projections retain their existing explicit authority contracts.

GGX validates final geometry, direction, placement, sizes and native translation conflicts before committing, independently of attribute order. Authored participating x/y conflict with authored position/global_position/transform/global_transform and top_level. Native setters diagnose invalid known scopes; outside-tree construction and incomplete editor fragments preserve authored storage until a containing scope exists. Native Godot transform methods remain native; subsequent layout restores participating translation.

Reactive auto/local/app changes retain keyed Nodes, focus, caret and subscriptions. Native Inspector history and packed scenes distinguish numeric zero from auto and preserve exact app strings. Generated managed children have no persisted owner. Source maps and diagnostics point to authored attributes/spread keys.

Open [Geometry.tscn](../examples/geometry/Geometry.tscn) for neutral overlap, partial Stack/Wrap/Grid, retained input, reactive auto reset, resized panels, scroll and mixed/application HUD examples. [Testing](TESTING.md) documents the isolated paired Linux acceptance. Text wrapping, external GogoDemo, 3D positioning redesign and publication are outside this slice.
