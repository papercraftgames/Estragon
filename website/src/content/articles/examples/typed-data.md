---
section: examples
slug: typed-data
order: 5
title: Hydrate typed data
description: Populate a native list from plain data and edit one row through its model.
sources: [examples/data/Gallery.gogo, examples/data/Gallery.tscn, examples/data/Inventory.gogo, examples/data/Item.gogo, examples/data/Details.gogo, docs/TYPED_DATA.md]
example: {"group":"state","source":"examples/data/Gallery.gogo","sourceSha256":"8e50155c75c1332c34ad49ee10a076feddd1ea39213dac32306d69256d4ef9e9","scene":"examples/data/Gallery.tscn","sceneSha256":"08a4864fdf4fe00721514d59e2a7061d924c10495ac3c04746996d7b2e254a49","installed":"checkout","proof":{"report":"docs/evidence/CORE03_COMPONENT_IDS.md","revision":"c4fd448f695f6d045bf9838e1fb174712218d2de","engines":["Linux 4.0.4","Linux 4.7.0"],"qualification":"The paired CORE-02 regression exercised this gallery after the explicit Entry row was added, including native row actions and nested data."},"capture":{"path":"tests/core_reactivity/id_evidence/data-4.7/data-game-900.png","sha256":"3ed461da787f3657bb86e70c2bfb0ef63fb9c2381ab7460aabc33317c14db52b","engine":"Linux 4.7.0","alt":"A native inventory with Rope and Lantern rows and a Use button per item.","caption":"Paired typed-data regression at c4fd448."}}
snippets:
  - {"id":"inventory-model","title":"Declare the typed collection","note":"This model preloads its companion Item.gogo through the generated Item Script.","path":"examples/data/Inventory.gogo","from":1,"to":6,"sha256":"783e2da41de4fa408990e1aec8a1d945eb8e8ffe4ef577695f7fa3b7c0e7dd43","lang":"gogo"}
  - {"id":"hydrate-inventory","title":"Hydrate the typed Inventory field","note":"This is the Gallery host initializer. The Inventory and Item classes are supplied by the companion Gogo files.","path":"examples/data/Gallery.gogo","from":10,"to":10,"sha256":"f75f2ad827aba03efb1aacf923d08c6952239de69c6b9516ecc7bfb0a0b13959","lang":"gogo"}
  - {"id":"update-quantity","title":"Key the row and bind its action","note":"This helper and event method use the host aliases, companion Item model and per-gallery counters.","path":"examples/data/Gallery.gogo","from":22,"to":26,"sha256":"0b4c0be12fcdfcd21f2f25e7d5a35760ad873b8c7697b4740bea085edc556676","lang":"gogo"}
---

## Try it

Run the gallery and find the Rope and Lantern rows. Click **Use** on Rope.
The Rope quantity increases from its default of one while Lantern's authored
quantity remains two. The row titles and notes are part of the typed model.

## Read the code

- [The inventory model](#inventory-model) declares `items: ArrayCollection[Item]`.
  Its companion item has typed fields and an observable nested details model.
- [The initial assignment](#hydrate-inventory) supplies plain Dictionaries and
  an Array to typed Gogo state. Gogo hydrates compatible types and uses authored
  defaults for omitted fields.
- [The row action](#update-quantity) gives each row its item ID as a key. The
  named handler binds the item object and writes its quantity. Its bindable
  getter read participates in the row's render scope.

See the [collection and hydration API](/api/data/#hydrate-and-serialize).
Continue with [reusable layout presets](/examples/layout-presets/).
