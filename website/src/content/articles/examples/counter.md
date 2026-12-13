---
section: examples
slug: counter
order: 1
title: Run the Counter
description: Trace a native button press from a named handler to a retained text update.
sources: [README.md, packages/estragon/README.md, docs/PACKAGING.md, examples/counter/Counter.gogo, examples/counter/Counter.tscn]
example: {"group":"foundations","source":"examples/counter/Counter.gogo","sourceSha256":"4c72e9e2a2500bd40d33c61f498e75d71694680c16038a01854258a339a16d9a","scene":"examples/counter/Counter.tscn","sceneSha256":"0bb5756251b6cf841890dfab11d321d6f4da98c25993407018125f1469ce95f3","installed":"counter","proof":{"report":"docs/PACKAGING.md","revision":"5478f0e6b4a23069db85e60ef7ad11566dc16865","engines":["Linux 4.0.4","Linux 4.7.0"],"qualification":"The archived consumer report covers increment, reset, resize and regeneration in a direct Yarn project."},"capture":{"path":"docs/evidence/p05/fast-release/4.7/package/4.7/direct-package-one.png","sha256":"53e681cae08e1f377b5f56add4322372a89d717d77b2a7053bb5a128e8a5af53","engine":"Linux 4.7.0","alt":"The native Counter reads Count: 1 with increment and reset buttons.","caption":"Archived P05 installed-package run at 1585cac."}}
snippets:
  - {"id":"imports-and-count","title":"Script aliases and the bindable count","note":"These lines come from the repository checkout. The packaged Counter steps adjust the addon preload prefix.","path":"examples/counter/Counter.gogo","from":1,"to":9,"sha256":"3ac64bb245b0009dfbad06b544e44a8c30891bf35f12bf4cd4459bb1806a83c4","lang":"gogo"}
  - {"id":"counter-view","title":"Native Entry, label and button events","note":"This is the full view method. It relies on the declared aliases, count and named event methods in the complete file.","path":"examples/counter/Counter.gogo","from":16,"to":31,"sha256":"0435e13cd6af817fec2aa0c534ccf463ac85cdd7105410177faa5c8c9fb424c7","lang":"gogo"}
  - {"id":"counter-handlers","title":"Named handlers for increment and reset","note":"These methods live on the same host as the bindable count. Lifecycle and proof helpers are outside this range.","path":"examples/counter/Counter.gogo","from":33,"to":37,"sha256":"7fc2c557321c0abd71f5701bdbcc5616fff22114921218b82ca29b63218fd5dd","lang":"gogo"}
---

## Try it

[Try the Counter in the demo showcase](/demos/counter/), or open the native
scene locally using the commands below.

1. Click **+**. The text changes from **Count: 0** to **Count: 1**.
2. In the native scene, hold **+** with the mouse or hold Space while it has focus. The count keeps increasing until you release.
3. Click **Reset**. The same view returns to zero and Reset becomes disabled.
4. Resize the game window. The panel uses the Entry's viewport-relative width,
   and its inner stacks keep the controls arranged in the same scene.

## Read the code

- [Imports and state](#imports-and-count) select the Estragon widgets explicitly.
  `@bindable var count: int = 0` makes writes observable.
- [The GGX view](#counter-view) reads `self.count` in the Text's formatted String.
  `pressed={increment}` connects the button's native signal to a named handler.
- [The handlers](#counter-handlers) assign only the model value. The retained
  view uses that value to update the label and Reset's enabled state.

The [GGX guide](/docs/ggx/) explains the tags and [state and reactivity](/docs/state/)
describes why these writes schedule a render. Continue with
[native nodes and aliases](/examples/native-composition/).
