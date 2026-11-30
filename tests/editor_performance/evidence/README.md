# EDIT-PERF #245 raw local evidence

See `docs/evidence/EDIT_PERF_INTERACTIONS.md` for conclusions and source qualification.

Each run retains commands, engine/package provenance and actual result status. `packed/package-manifest.json` identifies the immutable payload; duplicate staged/unpacked source trees and tarballs are omitted. Instrumented baseline addon source is committed at82a96e7; final addon atb7f0c4a. A `--reference-package` run's `driver_source` is distinct from its older installed payload. Failed runs, interrupted runs and empty-counter fixture attempts are retained as failures/incomplete evidence, not passes.

`interactions.json` stores raw samples/counters; `latency.json` stores count/median/p95/max. Direct input dispatch is not processed-frame latency. Only the native-typing phase awaits processing and measures whole input frames; callback timing is separately profiled. In the final collector, `checks` persists every assertion. Counter/Large hashes in provenance must match baseline/after.

CORE03 and formatting result stage statuses/package manifests qualify their earlier frozen payloads. Logs can contain native engine whitespace and generated temporary paths; retained byte-for-byte. No runtime engine binaries, credentials, package source duplicates or temporary script UIDs are included. `files.sha256.json` records all other archived file hashes. `.gdignore` excludes only this evidence directory, not live fixtures.
