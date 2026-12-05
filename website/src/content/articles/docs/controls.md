---
section: docs
slug: controls
order: 5
title: Style and use controls
description: Use local styles, native text shaping and typed controls with Godot focus and input.
sources: [docs/STYLING.md, docs/TEXT.md, docs/NODE_UI.md, docs/FOCUS_KEYBOARD.md, docs/INPUT.md, docs/CHECKBOX.md, docs/RADIO.md, docs/SELECT.md, docs/NUMERIC_INPUT.md, examples/text/TextLayout.gogo, examples/text/TextLayout.tscn]
snippets:
  - {"id":"wrapped-text","title":"Wrap a native field description","note":"This Text belongs inside the native TextLayout gallery’s Entry. Its aliases and bindable font scale are in the full file.","path":"examples/text/TextLayout.gogo","from":19,"to":19,"sha256":"6435bbd4a750efd30e22c121b63fc55820ee872fc645890588e5d3f930ecda1e","lang":"gogo"}
---

## Style a native component

Author a local background, border and padding on the component. Use named side overrides for asymmetric insets. Text color, font and size are local to each eligible label or input. Reuse a lexical preset for common appearance. Authored styles have no automatic cascade across the scene.

## Make text reflow

Give the text a finite content width through its layout. Choose word-smart wrapping to break long words when needed. Text direction, alignment and the font's glyph coverage are separate concerns. Godot shapes and wraps the paragraph. [Text and Button API](/api/text-buttons/) lists the native enums and label options.

## Pick a value control

- Use [Checkbox or Toggle](/api/text-buttons/#toggle-and-checkbox) for a Bool.
- Use [Input](/api/choices/#input) for single-line String entry.
- Use [RadioGroup or Select](/api/choices/#radio-and-radiogroup) for one selection identified by a String.
- Use a [Slider or numeric input](/api/numeric/) for exact float or int model values.

Give a control an observable writable `value` path to participate in typed two-way binding. Use a named signal handler for actions such as submitting a field.

## Test focus and input

Tab follows eligible native tree order within the Entry's Viewport. Disabled and fully clipped controls are skipped. Click-only focus is omitted from Tab. Authored native focus paths retain priority when eligible. Godot's GUI owns text editing, menu input and overlapping native UI. Put game fallback input in the unhandled phase.

Use actual native Controls when your app needs their engine-defined accessibility semantics. Estragon's Node2D labels and focus endpoints provide a visual focus path and keyboard behavior, with limited accessible roles and associations.
