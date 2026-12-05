---
title: Counter
description: Press a button, change one bindable value and watch a native Godot view update while retaining its nodes.
platform: Browser + desktop
capabilities:
  - Bindable state
  - GGX composition
  - Viewport-relative layout
source:
  label: View Counter source
  href: https://github.com/papercraftgames/Estragon/blob/ab6b1c337441af80aa402b6023c35155dcaee7c1/examples/counter/Counter.gogo
launch:
  label: Open the browser Counter
  href: "#play"
poster:
  src: /examples/captures/counter.png
  width: 640
  height: 420
  alt: "The native Counter shows Count: 1, an increment button and a Reset button."
  caption: "The native Counter after one increment."
---

## Try the Counter locally

Copy the [native Counter commands](/examples/counter/#run-this-scene) for a
fresh or existing Estragon checkout. The walkthrough includes the scene and
annotated Gogo. Press **+** to change the count, then **Reset**.
Resize the window to see how the nested layout follows the viewport.

The browser Counter keeps its value for the running session. Closing the demo
or reloading the page starts a new count at zero.
