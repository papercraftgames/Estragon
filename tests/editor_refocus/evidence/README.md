# EDIT-PERF-02 raw evidence

See `docs/evidence/EDIT_PERF02_REFOCUS.md` for conclusions, exact commands, source qualification and limits. All engine work is official Linux4.0.4/pinned4.7 only.

`interactions.json` retains per-phase native profiler counts/timing arrays, actual focus events and focused frame gaps; `x11-focus.json` retains native window IDs, verified ancestry and controller timestamps. The separate callback-burst phase is not an actual-focus substitute. Focus dwell time/controller latency is not addon callback time. Frame gaps include native engine/rendering/scanner costs and away intervals are excluded.

`provenance.json`, `payload-manifest.json` and `packed/package-manifest.json` identify installed bytes, engine SHA256 and driver source. Reference-package runs deliberately separate the older installed addon from the newer test driver. Duplicate staged/unpacked trees and tarballs are omitted; source is committed. `results.json` statuses remain authoritative. Failed/aborted/controller-error/Docker-unavailable attempts are retained honestly, never promoted to passing acceptance.

The final refocus/change proof, #245 interaction proof and formatting/native Play regression use their stated immutable source payloads. `.gdignore` excludes only this archive, not live fixtures. No executable script source duplicates, engine binaries or temporary UIDs are included. `files.sha256.json` fingerprints all other archived files; logs preserve original whitespace.
