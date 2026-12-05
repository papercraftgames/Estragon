---
section: examples
slug: text-and-scroll
order: 8
title: Wrap text and scroll
description: Shape native labels, constrain a content box and keep form controls usable as the viewport changes.
sources: [examples/text/TextLayout.gogo, examples/text/TextLayout.tscn, docs/TEXT.md, docs/STYLING.md, docs/SCROLLING.md, docs/FOCUS_KEYBOARD.md]
example: {"group":"layout","source":"examples/text/TextLayout.gogo","sourceSha256":"64dc13f26fe656a9272db1832dd79e4daa70607cf8af2ec9500c03f64447c940","scene":"examples/text/TextLayout.tscn","sceneSha256":"541d522a92b8c40b6ba711e9be78c0731da1bd7fb88a96c3140e6c684b6912d9","installed":"checkout","proof":{"report":"docs/evidence/TEXT01_NATIVE_TEXT.md","revision":"3d0617ccff7f26a47ce46b4ffae6a42596bad052","engines":["Linux 4.0.4","Linux 4.7.0"],"qualification":"The paired graphical form and editor checks exercised wrapping, resizing, scrolling and focus on the same authored scene."},"capture":{"path":"tests/text/evidence/feature/4.7/text01-focus.png","sha256":"b4bc1b96b9c2e77bf50d8886d87c976b6c8eb314d7d1fb9ca226840e180138f5","engine":"Linux 4.7.0","alt":"A wrapped native form with multilingual labels, a short scroll pane and a visible focus outline.","caption":"Text layout native form capture at 3d0617c."}}
snippets:
  - {"id":"wrapped-label","title":"Shape a long field description","note":"This label and Input are children of the Entry in TextLayout.gogo. The host declares scale and value.","path":"examples/text/TextLayout.gogo","from":19,"to":20,"sha256":"b13dee64bd096316a390dff7e3ccd9c30961a8e121151a1a3700370f4c3de725","lang":"gogo"}
  - {"id":"rtl-label","title":"Lay out direction and alignment independently","note":"The full scene supplies the Grid and Text imports and the bindable font size.","path":"examples/text/TextLayout.gogo","from":21,"to":24,"sha256":"fcb9b349ff84f01b7795f1fd5019c2a29c40910c001af65d88fc541f0005aad4","lang":"gogo"}
  - {"id":"scroll-panel","title":"Give the scroll panel a finite height","note":"The Scroll VBox belongs to the outer Entry, which establishes the parent width.","path":"examples/text/TextLayout.gogo","from":25,"to":27,"sha256":"24324087ac1f603b1babbb82759c47ffb32eef8b8cc7d76e36d3358b4a4978f5","lang":"gogo"}
---

## Try it

1. Resize the native window. The long field description wraps to its available
   width and the Input follows its measured height.
2. Scroll inside the short multiline panel. The outer allocation stays the
   same while content moves inside the clip.
3. Tab through the eligible controls and press **Enter** on **Submit**.
   The native focus ring identifies the focused control, and the disabled
   button is skipped.

## Read the code

- [The introductory label](#wrapped-label) uses word-smart wrapping and reads
  the font size from bindable state.
- [The multilingual labels](#rtl-label) demonstrate native direction and
  independent physical alignment.
- [The bounded panel](#scroll-panel) has a 100px height, local padding and
  border, and vertical scrolling. Its child uses the available content width
  after the inside gutter.

Actual glyph coverage follows the fonts your Godot project loads. See
[Text properties](/api/text-buttons/) and [surfaces and scrolling](/api/surfaces/).
Continue with [native 3D layout](/examples/spatial-adapters/).
