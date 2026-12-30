# 05 Jellyfin / Emby integration

Cove for Roku, snapshot Development 0efe1d0 (v1.24.0), audit date 2026-12-30. Static audit: no device, no live server.
Source: worker B. Worker B checked Jellyfin behaviour against the Jellyfin server source on GitHub (master; 10.8.z for one enum) and Emby against Emby dev docs from search snippets only (web_extract was unavailable for them). Every Emby-specific item is therefore **Requires server validation**. Nothing was run on a live server.

## 1. Verified OK (no finding; worker B, code and upstream source)

- **Auth headers.** Jellyfin: `Authorization: MediaBrowser Device, DeviceId, Version, Token` (Api.bs:17-33); Jellyfin URL-decodes header values, so encodeUriComponent on the device name is correct. Emby: falls back to X-Emby-Authorization + X-Emby-Token after a 401 (afterAuth, Api.bs:610-634).
- **Token in URLs.** `ApiKey` for Jellyfin, `api_key` for Emby; Jellyfin gates api_key/X-Emby-Token behind EnableLegacyAuthorization (as the code comment says). tokenSafeTarget keeps the token off other hosts/ports and https->http downgrades (Util.bs:316-333).
- **URL building.** Trailing slashes stripped; base path (/emby, /jellyfin) kept.
- **Stream indexes.** opts.audio and opts.sub are the server's MediaStream.Index (Tracks.bs:47), not UI positions; subtitle URLs use that index (Playback.bs:857-861).
- **Tick conversion.** ticks() multiplies as LongInteger (no 32-bit overflow); parseJson LongInteger behaviour for large ticks Requires hardware validation (display/resume only). Truncation: PLAYER-018.
- **Stopped once per session** (stopReported flag, PlayerScreen.bs:4098-4106).
- **Jellyfin cleanup.** POST /Sessions/Playing/Stopped kills jobs for deviceId+playSessionId (PlaystateController.cs:254); DELETE /Videos/ActiveEncodings needs both params (HlsSegmentController.cs:107-117). 'DELETE only if Stopped fails' is consistent with this.
- **JSON numeric types.** Jellyfin JsonDefaults AllowReadingFromString: the string MinSegments deserialises; DeviceProfile has no MaxWidth so Cove's MaxWidth is ignored (dead data, harmless).
- **HLS level limit.** The Jellyfin h264 Container hls / SubContainer ts VideoLevel rule matches how master's StreamBuilder/CodecProfile apply SubContainer for hls (CodecProfile.cs:55-67, StreamBuilder.cs:1081-1093).
- **Retries/timeouts bounded**: legacy route once, auth shape once, player errors same-stream once then converted once, Quick Connect max 200 polls, subtitle whole-track once. Timeouts 15 s default, 30 s PlaybackInfo, asyncCancel on timeout (Api.bs:148-173).
- **401/403**: authRefused triggers one rate-limited check (60 s) before asking for re-login; a film already playing defers sign-in to close. Identity in the tags so a stale answer for another profile is ignored (MainScene.bs:3514-3560). See PLAYER-011 for the 403-on-PlaybackInfo side effect.
- **Log redaction**: all logging through Log.line -> Util.redact; one `print` (Log.bs); no URL with a token logged unredacted; passwords and QuickConnect secrets not logged. Gaps: PLAYER-021.
- **Orphaned transcodes**: orphanPlayTask/onOrphanStream end superseded sessions; deletes run through the scene-level tasks holder, surviving player close.

## 2. Server differences that matter

| Topic | Jellyfin | Emby | Evidence / status |
|---|---|---|---|
| H.264 level cap for HLS copy | Yes: VideoLevel <= 42, Container hls, SubContainer ts (PR #310, merged in 0efe1d0) | None (comment: 'Emby isn't verified and stays as it was') | Jellyfin: device-tested by Liviu on Streambar (five titles pass, MKV streaming on). Emby not tested; PLAYER-029 Requires server validation + hardware validation |
| Stopped ends the encoder | Yes (PlaystateController.cs:254); DELETE only if Stopped fails | Reported not to (third-party note); Cove sends DELETE x3 at 0/2/6 s | Emby verb/route PLAYER-035 Requires server validation |
| Auth shape | Authorization: MediaBrowser ... | Authorization first, fallback X-Emby-Authorization + X-Emby-Token on 401 | PLAYER-048; POST may be sent twice once |
| Failed:true Stopped | Returns early (no UpdatePlayState/PlayCount) per worker B's reading of SessionManager.cs | UNVERIFIED | PLAYER-019 |
| Trick-play preview | Tile sheets (trickplayInfo, Playback.bs:1066-1100) | BIF (readBif) | PLAYER-040 (Jellyfin tile texture), PLAYER-012 (BIF tmp: files) |
| Burn-in / subtitle method | SubtitleMethod=Encode | SubtitleMethod=Encode + AllowVideoStreamCopy=false + EnableAutoStreamCopy=false | Playback.bs:370-372; PLAYER-006 |
| DirectPlay URL | hand-built /Videos/{id}/stream?static=true... | same; DirectStreamUrl ignored | PLAYER-049 |
| Max audio channels | 6, or 8 with E-AC3 first (Playback.bs:104-113) | 6 | worker C notes |
| Segments / intros | Segments GET (onInfo 695) | n/a in the code paths read | Skip intro needs server markers (Requires server support) |

## 3. Reporting contract used by Cove

Start: POST /Sessions/Playing at the first frame; Progress every 10 s (+ Ping while paused); Stopped once per PlaySessionId at close, restart, finish; Failed:true for same-stream retries (PLAYER-019); watched mark by markIfWatched only for credits < 90 % (needsPlayedMark). All through fire() (one attempt, 15 s timeout, no response handling: PLAYER-009). Position: whole seconds (PLAYER-018), 0 ambiguous (PLAYER-020).

## 4. Transcode-decision facts (code)

- Start MKV Files as a Stream defaults ON: EnableDirectPlay=false & EnableDirectStream=false & AllowVideoStreamCopy=true for every MKV (Playback.bs:441-450, 498-504); measured by the author 7.8 s -> 1.8 s (worker B, not re-measured). PLAYER-031.
- nostream (server offers no way) -> nextStartMode remux -> convert once (m.nsRetried).
- Burn-in path forces <= 20 Mbit/s, MaxWidth 1920 (PLAYER-006, PLAYER-002).
- StartTimeTicks never sent (PLAYER-058); AutoOpenLiveStream=true without LiveStreamId (PLAYER-051); DeviceId from getChannelClientId() (PLAYER-050).

## 5. Findings in this area

| Final ID | Title | Severity | Status | Server | Verified |
|---|---|---|---|---|---|
| PLAYER-002 | A failed subtitle download (any HTTP >= 400) escalates to a forced video transcode (burn-in) | P3 | confirmed | Both | yes |
| PLAYER-009 | Playback reports (Start/Progress/Stopped) are fire-and-forget: no retry, no queue | P3 | confirmed | Both | yes |
| PLAYER-013 | Stopped is not sent when switching title / restarting before the first frame (close() does send it) | P4 | confirmed | Both | yes |
| PLAYER-019 | Failed:true Stopped is sent for sessions that played (mid-film error / same-stream retry); Jellyfin then skips the user-data update | P4 | confirmed | Both (esp. Jellyfin) | yes |
| PLAYER-020 | Zero position is ambiguous in the Stopped report (lastPos kept on a real 0; Video node reading 0 trusted when started) | P4 | confirmed | Both | yes |
| PLAYER-035 | Emby ActiveEncodings cleanup verb/route not confirmed in current docs | P3 | risk | Emby | partly |
| PLAYER-048 | Emby gets Authorization: MediaBrowser first rather than X-Emby-Authorization (fallback on 401 may resend a POST once) | P4 | risk | Emby | no |
| PLAYER-049 | Direct Play URL is hand-built; DirectStreamUrl is ignored | P4 | risk | Both (Emby more) | no |
| PLAYER-050 | DeviceId comes from getChannelClientId() | P4 | risk | Both | no |
| PLAYER-051 | AutoOpenLiveStream=true without LiveStreamId handling | P4 | risk | Both | no |
| PLAYER-058 | StartTimeTicks is never sent to PlaybackInfo | P4 | enhancement | Both | no |

## 6. Server validation items (need a live Jellyfin/Emby; none executed)

See 15_VALIDATION_RESULTS.md section 5 for the numbered list.

## 7. URLs consulted by worker B

Jellyfin master source on raw.githubusercontent.com (TranscodingProfile.cs, DeviceProfile.cs, CodecProfile.cs, StreamBuilder.cs, PlaybackStopInfo.cs, SessionManager.cs, PlaystateController.cs, HlsSegmentController.cs, VideosController.cs, MediaInfoHelper.cs, AuthorizationContext.cs, JsonDefaults.cs; release-10.8.z ProfileConditionValue.cs); dev.emby.media reference pages (PlaybackInfoRequest, getItemsByIdPlaybackinfo, postSessionsPlaying, postSessionsPlayingStopped, postVideosActiveencodingsDelete); Emby.ApiClient ApiClient.cs and a third-party note (search snippets only). The consolidator did not re-fetch any of them.
