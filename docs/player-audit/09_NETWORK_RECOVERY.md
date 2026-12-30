# 09 Network recovery

Cove for Roku, snapshot Development 0efe1d0 (v1.24.0), audit date 2026-12-30. Static audit: no device, no live server.

All rows are derived from code (workers B, D, F); **none was exercised** against a server or a fault-injecting proxy. 'Position kept' = resume point preserved on retry (Playback.errorResumeAt / stopPositionSecs).

## 1. Condition vs behaviour matrix

| Condition | Where it surfaces | Behaviour (code) | Auto retries | Position kept | Loader cleanup | Loop risk | Findings |
|---|---|---|---|---|---|---|---|
| HTTP 400 on PlaybackInfo | PlayTask -> errorKind http | Generic panel 'The server answered with error 400.' (Api.describeFailure); user-driven Try Again | 0 | yes | yes (showPlayError hides) | none | PLAYER-011 |
| HTTP 400/415/501 on subtitle download | cueStep | burn-in restart (correct trigger) | 1 (burn-in) | yes | n/a | none (opts.burn guard) | PLAYER-002 |
| HTTP 401 | Api.afterAuth | Retries once with legacy Emby headers (once per origin); then authRefused -> sign-in check <= 1/60 s; message 'The server refused the sign-in (401).' | 1 | stop report on re-sign-in path | yes | none | - |
| HTTP 403 on PlaybackInfo | Api.signalRefused | Treated like 401: authRefused check (rate-limited 60 s) + generic panel; may bounce user to re-sign-in | 0 | yes | yes | none | PLAYER-011 |
| HTTP 404 on PlaybackInfo | describeFailure | Generic panel; Jellyfin legacy route fallback once; item 404 -> 'isn't available' | 1 (route) | yes | yes | none | PLAYER-011 |
| HTTP 404 on subtitle | cueStep | burn-in restart (any code >= 400) | 1 | yes | n/a | none | PLAYER-002 |
| HTTP 429 | describeFailure | Generic text; no Retry-After, no back-off; user-driven retry | 0 | yes | yes | none | PLAYER-011 |
| HTTP 5xx on PlaybackInfo | describeFailure | Generic text; user-driven retry | 0 | yes | yes | none | PLAYER-011 |
| HTTP 5xx on subtitle | cueStep | burn-in restart (full video transcode) | 1 | yes | n/a | none | PLAYER-002 |
| Timeout (info 15 s / PlaybackInfo 30 s) | ApiTask code -1 'didn't answer in time' | Panel with Try Again (user); watchdog 45 s -> converted retry once -> panel | 0-1 | yes | yes | none | - |
| Slow network at start | info 15 s, PlaybackInfo 30 s, watchdog 45 s | converted retry once -> panel 'no start' | 1 | startAt | showPlayError hides | none | - |
| Connection lost mid-stream | Video node error | same stream once -> converted once -> panel | 2 | errorResumeAt | showPlayError | none | PLAYER-010 |
| Connection lost mid-stream, node stays in buffering | no error raised | Spinner indefinitely; Back works | 0 | n/a | n/a | none | PLAYER-028 (Requires hardware validation) |
| Malformed JSON | ParseJson -> invalid; whole task in try/catch -> code -1 | callers check invalid; on a 200 with a bad body streamFrom returns invalid -> 'nostream' (misleading message, worker F) | nostream: 1 | n/a | yes | none | PLAYER-068 (untested) |
| Invalid HLS manifest / unplayable | Video error (e.g. -3 'corrupt playlist') | converted retry once -> panel | 1-2 | yes | yes | none | PLAYER-029 (Emby), PLAYER-010 |
| Missing media file | PlaybackInfo/stream error; IsMissing items rejected before play | panel | 0 | yes | yes | none | - |
| Transcode failure / server refuses transcoding | nostream or Video error | nostream -> remux -> convert once (m.nsRetried); early end/video error -> converted retry/panel | 1 | yes | yes | none | - |
| Subtitle download failure (timeout / empty) | cueStep 'failed' | whole-track one retry after 5 s (subAutoRetried), toast, playback continues | 1 | yes | n/a | none | - |
| Progress/Stopped report fails | fire() | dropped silently (15 s timeout, no response handling); Jellyfin DELETE follow-up only | 0 | n/a | n/a | none | PLAYER-009 |
| Emby ActiveEncodings DELETE rejected | fire() | no fallback verb | 0 | n/a | n/a | none | PLAYER-035 (Requires server validation) |
| Late answer after Back / title switch | isSameNode, visitGen, m.closing, subGen | dropped | n/a | n/a | n/a | none | verified OK (workers A, D) |

## 2. Retry ladder (bounded, no unbounded loop found)

Legacy route once; auth shape once; nostream once (nsRetried); same-stream once (sameRetried); converted once (retried); subtitle whole-track once (subAutoRetried); burn-in once (opts.burn guard); Quick Connect <= 200 polls. Counters are per title and never decay (PLAYER-010).

## 3. Gaps

- No differentiated 403/404/429/5xx handling (PLAYER-011).
- No stall watchdog after the first frame (PLAYER-028).
- Reports are one-shot (PLAYER-009).
- No automated test of PlayTask/ApiTask failure paths (PLAYER-068); worker F's harness gap is the reason this matrix is code-derived only.

Validation of this matrix: 15_VALIDATION_RESULTS.md section 4 (fault-injection via reverse proxy) and 12_TEST_PLAN.md PLAYER-T-070..-079.
