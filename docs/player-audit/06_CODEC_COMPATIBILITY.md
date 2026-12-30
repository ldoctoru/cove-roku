# 06 Codec compatibility

Cove for Roku, snapshot Development 0efe1d0 (v1.24.0), audit date 2026-12-30. Static audit: no device, no live server.

**Basis.** Derived from Playback.profile, DeviceCaps and the player code (worker B, worker C notes). It describes what the *app asks the server for*, not what a Roku model decodes. No hardware claim is made without evidence. Cells marked `caps` depend on roDeviceInfo at runtime (caps.hevc, hevc10, hevc4k, hdr10, hlg, dolbyVision, eac3, ac3, dts) and are UNVERIFIED for any specific model.

**Device evidence available (the only one).** PR #310 (merged, 0efe1d0): Jellyfin-only H.264 level <= 4.2 HLS cap; device-tested by Liviu on Streambar + Jellyfin with One Shot, Murder on the Orient Express, Focker In-Law, The Fix, Ghost Soldier: all pass, MKV streaming on. Emby not tested. Earlier failing evidence: H.264 level 5.0/5.1 failed in HLS remux with Roku error -3 'invalid or corrupt playlist'. These titles' levels are not stated in the inputs, so which of them are level > 4.2 is UNVERIFIED.

Legend: Remux = HLS-ts copy (video copied, audio per row). With 'Start MKV Files as a Stream' ON (default) a Native MKV becomes Remux (PLAYER-031).

## 1. Video

| Video | Native | Remux required | Audio transcode | Video transcode | Unsupported | UNVERIFIED |
|---|---|---|---|---|---|---|
| H.264 8-bit, <= 1920 wide, level <= 4.2 | mp4/m4v/mov/ts; mkv when MKV streaming OFF | mkv when MKV streaming ON (default); avi, webm | - | - | - | Per-model decode; HLS source container |
| H.264 level > 4.2 (<= 1080p) | mp4/mov/ts (per profile) | mkv/avi/webm on Emby (no cap); Jellyfin: HLS copy not allowed above 4.2 | - | Jellyfin: remuxed mkv above 4.2 is re-encoded (cap); Emby: only after a Roku error -> converted retry | - | Emby: whether the server honours or fails the level (PLAYER-029); Streambar-class error -3 at 5.0/5.1 is earlier failing evidence |
| H.264 8-bit, > 1920 wide | - | - | - | all containers (MaxWidth 1920) | - | - |
| H.264 10-bit | - | - | - | all containers | - | - |
| HEVC 8-bit SDR | caps.hevc: mp4/mov/ts (mkv if MKV streaming OFF) | mkv with MKV streaming ON; avi/webm | - | when caps.hevc is false | - | Per-model decode |
| HEVC 10-bit SDR | caps.hevc10 | mkv (default); avi/webm | - | without caps.hevc10 | - | Per-model decode |
| HEVC > 1920 wide (4K) | caps.hevc4k | mkv (default) | - | without caps.hevc4k | - | Per-model decode; copied HEVC keeps source width via copyMaxWidth (Playback.bs ~362) |
| HDR10 / HDR10+ | if hdr10 display (HDR10+ dynamic metadata use UNVERIFIED) | mkv (default): DV RPU / HDR10+ metadata may not survive an ffmpeg copy into mpegts (PLAYER-031) | - | when display lacks hdr10 | - | Dynamic metadata, display negotiation (only logged) |
| HLG | if hlg display | mkv (default) | - | otherwise | - | - |
| Dolby Vision P8.1 (HDR10 base) | if hdr10 or DV display (base layer) | mkv (default) | - | otherwise (tone-mapped to SDR by the server) | - | DV rendering |
| Dolby Vision P5 | only with a DV display | - | - | otherwise | - | DV rendering |
| Dolby Vision P7 (FEL/MEL) | via HDR10 base layer | - | - | - | - | Entire row UNVERIFIED |
| VP9 | - | - | - | all containers (no capability probe, PLAYER-033) | - | Whether some models decode it natively |
| AV1 | - | - | - | all containers (PLAYER-033) | - | same |
| MPEG-2, VC-1, MPEG-4 ASP | - | - | - | all containers | - | - |
| Any video + image subtitle picked (PGS/VobSub/DVB) | - | - | - | forced: <= 20 Mbit/s, 1080p, H.264 (PLAYER-006) | - | - |
| Any video + text subtitle (SRT/ASS/...) | unchanged (Cove draws it) | - | - | only if the SRT download fails with HTTP >= 400 (PLAYER-002) | - | Text codecs outside isTextCodec are treated as image (PLAYER-030) |

## 2. Audio (video copied or Native)

| Audio | Native | Remux required | Audio transcode | Video transcode | Unsupported | UNVERIFIED |
|---|---|---|---|---|---|---|
| AAC | mkv/mp4/mov/ts | avi/webm | - | - | - | - |
| MP3 | mkv/mp4/mov/ts | - | avi/webm (mp3 not in HLS audio list) | - | - | - |
| FLAC | listed for all native containers | - | avi/webm | - | - | Per-container decode (PLAYER-034) |
| AC-3 | if caps.ac3 | avi/webm if caps.ac3 | otherwise | - | - | Per-model |
| E-AC-3 (incl. Atmos JOC) | if caps.eac3 | avi/webm if caps.eac3 | otherwise | - | - | Atmos pass-through |
| DTS core | only with Settings DTS passthrough ON and caps.dts | - | otherwise (E-AC3/AC3, AAC for stereo); avi/webm | - | - | Receiver acceptance |
| DTS-HD MA / HRA / DTS:X | same as DTS core: codec 'dts' without profile condition (PLAYER-032) | - | otherwise | - | - | Lossless pass-through |
| TrueHD / TrueHD Atmos | - | - | E-AC3/AC3 (object data lost) | - | - | - |
| Opus / Vorbis | - | - | yes (no capability check, PLAYER-033) | - | - | Native decode on some models |
| PCM / ALAC / WMA / other | - | - | yes | - | - | - |
| Channels > 'Maximum channels' setting | - | - | downmix via VideoAudio CodecProfile (even native codecs) | - | - | - |

## 3. Containers

| Container | Native | Remux required | Audio transcode | Video transcode | Unsupported | UNVERIFIED |
|---|---|---|---|---|---|---|
| mkv | yes (MKV streaming OFF) | yes (MKV streaming ON, default) | - | - | - | - |
| mp4, m4v, mov | yes | - | - | - | - | Per-container codec pairs (PLAYER-034) |
| ts | yes | - | - | - | - | - |
| avi | - | yes (h264/hevc) | - | otherwise | - | - |
| webm | - | h264/hevc (rare) | - | VP9/AV1 | - | - |
| hls (as a source container) | - | - | - | - | - | yes (not produced by library items) |
| mpeg-ps / vob / iso / bluray folders | - | - | - | - | by the profile's DirectPlay list | Server handling |

## 4. The H.264 level 5.x finding

- **Fact (code):** `h264HlsLevelProfile()` (Type Video, Codec h264, Container hls, SubContainer ts, VideoLevel LessThanEqual 42, IsRequired false) is added only when jellyfin=true (Playback.bs:56-60, 92-102; consolidator re-read). The code comment records that a Streambar failed every playlist naming level 5.0/5.1 (error -3, 'corrupt playlist') though it plays the same files directly.
- **Device evidence:** five titles pass on Streambar + Jellyfin after PR #310; Emby not tested.
- **Open (Emby): PLAYER-029**, P3 risk. Whether Emby honours Container hls VideoLevel on a copy decision is not documented in what worker B could read. Predicted effect if it does not: Roku error -> `convert` retry -> full transcode, repeated on every Play because convertMemo is not persisted. Needs Emby server validation and a device test (see 15_VALIDATION_RESULTS.md).

- **Trade-off on Jellyfin:** an MKV above level 4.2 remuxed with streaming ON is re-encoded rather than copied (worker B's matrix). Whether Direct Play of such files would work on a given model is UNVERIFIED.

## 5. Unnecessary-transcoding summary

| Final ID | Trigger | Effect |
|---|---|---|
| PLAYER-002 | Subtitle download HTTP >= 400 | Forced video burn-in transcode |
| PLAYER-006 | Image subtitle picked | 4K HDR -> 1080p SDR H.264 (by design; warning missing) |
| PLAYER-030 | Text codec not in isTextCodec | Labelled and treated as burned-in |
| PLAYER-031 | MKV streaming default ON | Server remux on every MKV start (not a transcode; DV/HDR10+ metadata risk) |
| PLAYER-033 | VP9/AV1/Opus never offered | Converted even where the model might decode them |
| PLAYER-032 | DTS without profile condition | Lossless DTS-HD may direct-play (receiver dependent) |
| PLAYER-010 | Second mid-film blip | Rest of session transcoded |
| PLAYER-029 | Emby level 5.x remux failure; memo not persisted | Full transcode on every Play (predicted) |
