---
section: docs
slug: gogo
order: 2
title: Gogo syntax
description: Use GDScript-style declarations, native types, functions and typed observable properties.
sources: [docs/GOGO_LANGUAGE.md, docs/BINDABLE_PROPERTIES.md, docs/EDITOR.md, examples/counter/Counter.gogo, examples/bindable/Model.gogo]
snippets:
  - {"id":"counter-state","title":"A typed field in the Counter","note":"The field is shown without the rest of the host. Run the Counter scene for the full component.","path":"examples/counter/Counter.gogo","from":9,"to":9,"sha256":"caf863d48c754cf9d2c7a7ebf310b4c92097f8a109b45661af10d720c9e3b066","lang":"gogo"}
  - {"id":"bindable-model","title":"A code-only observable model","note":"This is the example Model.gogo script. Its companion scene and derived model are in examples/bindable.","path":"examples/bindable/Model.gogo","from":1,"to":11,"sha256":"496190f03c36188384101badf3210aeeaa433ae8316a53905f08b6421947e9c2","lang":"gogo"}
---

## Files and declarations

Author Gogo in `.gogo` files. Use ordinary indentation, `extends`, `class_name`, `var`, `const`, typed function parameters and return types, and Godot's `preload()`. Godot validates generated GDScript in the actual project context. Use native GDScript APIs appropriate to your engine version.

The addon emits typed GDScript and source maps. Keep normal Godot lifecycle methods and native signals on the host. Code-only Gogo classes may extend `RefCounted` or `Resource` and act as typed data models.

## Add typed observable state

Use lowercase `@bindable` on a typed top-level instance variable, or put the standalone annotation before `extends` or `class_name` to cover the class's eligible owned fields. A changed value emits a native `<name>_changed(previous, value)` signal in the field's type. Initialization and equal writes are quiet.

Use the generated setter for ordinary assignment and keep effects in handlers and lifecycle methods. Custom typed accessors and class-level typed `@onready` properties require a separate ordinary declaration. Static, inferred and local variables remain ordinary GDScript-style values. For broader behavior, see [state and reactivity](/docs/state/).

## Compose or call methods

A function containing GGX returns a description. An ordinary helper can take explicit state arguments and return data, labels or other regular values. Pass any changing state as arguments when using an ordinary helper inside a render method so that its cached result follows your inputs.
