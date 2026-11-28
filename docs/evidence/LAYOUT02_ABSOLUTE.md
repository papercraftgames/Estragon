# LAYOUT-02 #204 — local absolute positioning

Implementation and verification in progress on `codex/issue-204`, based on merged main `2e55ade`. No PR is open yet. This record will be completed with immutable source/package/engine provenance and paired local acceptance before review delivery.

Baseline before production edits: both official Linux4.0.4 and pinned Linux4.7.0 passed the existing95 pure layout assertions. Separate native-property/flow probes confirmed missing absolute as expected and preserved ordinary flow placement/retained children. Development probes now cover the new pure contract, native placements, transparent Gogo interaction, typed rejection, scope repair, scrolling and persistence. These are development checkpoints, not final review proof.

Manual interactive smoke, other platforms/engine minors and OS-specific input/assistive technology remain UNTESTED. Physical keyboard tests are not an acceptance requirement. No release-time certification/consumer tests, tags or publishing are run.
