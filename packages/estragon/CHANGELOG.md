# Release notes

## Unreleased

- Debug games can opt into committed GGX source provenance for native selection, including ID-less elements, custom components and retained occurrences during Live View.
- The separately negotiated managed application rename capability prepares verified field, bindable, method and component-alias edits over exact caller inventories. It refuses unresolved native and serialized name dispatch.

- Editor workers can negotiate v1 authored Gogo references and prepare rename over revisioned buffers. Rename preparation returns exact edits and stops when source identity or completeness is uncertain.
- GGX passes native Vector3 degree and radian rotations through to Node3D. Changing units and removing a spread restores the shared native rotation default.
- Same-host updates can reuse committed descriptions for unchanged plain native leaves. Native parentage, sibling names, foreign children and layout context continue through live checks.
- The selected-resource export guide documents how to include the generated Gogo scripts, native runtime and project assets in stock Godot exports.
- Cold addon activation refreshes the Godot filesystem index after registering Gogo, including on 4.0.4.
- Updated installation and Counter instructions, current Gogo and widget references, and Live View restart guidance.

## Published beta snapshot

[Beta.60](https://github.com/papercraftgames/Estragon/actions/runs/47275079160) was published on the npm `beta` dist-tag. Its change from beta.59 is [large-file compiler analysis reuse](https://github.com/papercraftgames/Estragon/pull/266). The following summarizes capabilities shipped through beta.60 across multiple betas.

- **Gogo authoring.** Reactive GGX functions and render-call memoization, typed observable collections and plain-data hydration, implicit typed two-way values, and named component IDs. [CORE-01](https://github.com/papercraftgames/Estragon/issues/195) · [CORE-02](https://github.com/papercraftgames/Estragon/issues/200) · [CORE-03](https://github.com/papercraftgames/Estragon/issues/243).
- **Native UI and layout.** Text, input and selection controls, bounded geometry, responsive Grid recipes, and scoped application-relative clip escape within an Entry2D. [Text](https://github.com/papercraftgames/Estragon/issues/205) · [Responsive layout](https://github.com/papercraftgames/Estragon/issues/207) · [Clip boundaries](https://github.com/papercraftgames/Estragon/issues/262).
- **Native editor.** Gogo source and scene attachment, highlighting, completion, formatting, diagnostics and state-preserving Live View for compatible saves. Beta.60 includes reuse of authored compiler analysis and eligible Live View method tokens. [Editor](https://github.com/papercraftgames/Estragon/blob/main/docs/EDITOR.md) · [Live View and compiler performance](https://github.com/papercraftgames/Estragon/issues/259).
- **Distribution.** Yarn installs directly into `node_modules`. The owner-published GitHub prerelease tag supplies the staged npm and plugin versions. The release workflow builds the curated package and publishes via npm Trusted Publisher with provenance. [Packaging and release policy](https://github.com/papercraftgames/Estragon/blob/main/docs/PACKAGING.md).

## Earlier beta milestones

The initial [public beta](https://github.com/papercraftgames/Estragon/issues/104) shipped the native compiler/editor, typed Gogo bindables, retained conditional and keyed composition, layout-first 2D widgets and bounded 3D adapters. [P02](https://github.com/papercraftgames/Estragon/issues/111) subsequently replaced the relocated-addon install contract with direct Yarn consumption.
