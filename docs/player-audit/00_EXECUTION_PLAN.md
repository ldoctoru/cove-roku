# Cove for Roku: execution plan from the player audit (2026-12-30)

Base: Development 0efe1d0. Source of truth: docs/player-audit/ (14_REMEDIATION_PLAN.md, 16_FINDINGS.csv). Every step: branch agent/claude-<task> from Development, tests first, lint + build + brs + node green, PR, CI, device check by Liviu, merge only on Liviu's OK. One PR per work package (WP).

## Step 0: Validation first (Liviu, no code) - 30 min
- V1 Emby: play one H.264 level 5.x MKV (e.g. One Shot) on Emby, MKV streaming ON. Result decides WP-9.
- V2 Instant Resume check on the Streambar (settings/manifest): does app resume after Home? Decides WP-17 (run_as_process).
- V3 Network cut: cut Wi-Fi 20 s mid-film, restore. Notes for WP-7.
- V4 Romanian subtitle with ș ț on screen (system font). Decides WP-17.

## Wave 1: safe fixes, no behaviour choices (low risk)
1. WP-1 error-panel guard (PLAYER-001, 027, 014, 015, 045). Only P2. Small.
2. WP-4 subtitle download errors + HTTP error messages (PLAYER-002, 011).
3. WP-6 subtitle text fixes: tags, entities, cue cap (PLAYER-007, 008, 053, 052).
4. WP-2 seek clamps (PLAYER-017, 023, 025, 016).
Release candidate: v1.24.1 after Wave 1 (Liviu decides).

## Wave 2: reliability (needs device test)
5. WP-3 reporting semantics (013, 018, 019, 020) and WP-12 bounded Stopped retry (009).
6. WP-7 retry counter decay + stall watchdog (010, 028, 057). Medium risk, uses V3.
7. WP-8 preview/cleanup (012, 041, 061, 024, 026).
8. WP-10 redaction and logs (021, 072, 056).

## Wave 3: defaults and product decisions (Liviu chooses)
9. WP-5 language matching (003, 004, 005, 022): changes default track choice. Needs OK on rules (e.g. forced vs full, SDH).
10. WP-14 UX polish (006 label/warning for image subtitles, 062, 063, 064-067, 060).
11. WP-9 Emby (029, 035, 048): code only if V1 fails.

## Wave 4: measure, then optimise; architecture
12. WP-11 overlay perf (042, 046), WP-16 trickplay/start chain (040, 054, 055): need on-device measurements first.
13. WP-13 tests harness for fallback and failures (068, 069, 073, 074): before any split.
14. WP-15 codec capabilities (030-034), WP-17 platform checks (036-039, 043, 044, 047, 049-051, 058, 059): after validation.
15. WP-18 split PlayerScreen.bs and dead code: last, characterisation tests first, high risk.

## Not planned
Rejected: PLAYER-075 (Play on credits card is by design), PLAYER-076. Premium items (audio delay etc.) wait for platform evidence.

## Decisions needed from Liviu
1. Start with Wave 1 now? (yes/no, which WPs)
2. Bundle Wave 1 into one release v1.24.1, or ship with later waves?
3. Add the audit reports to the repo under docs/player-audit/ via a PR?
4. Run V1 (Emby level 5.x) before Wave 3?
