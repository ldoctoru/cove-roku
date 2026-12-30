# 07 Audio and subtitles

Cove for Roku, snapshot Development 0efe1d0 (v1.24.0), audit date 2026-12-30. Static audit: no device, no live server.
Source: worker C plus consolidator re-run of the three replay scripts (`python3 -I`, exit codes below). The scripts mirror the BrightScript functions in Python; they are logic replays, not device runs.

## 1. Verified OK (worker C)

- Audio and subtitle indexes use MediaStream.Index (Tracks.fromItem `index: s.Index`; findAudio/findSub compare Index), except rokuAudioTrack (PLAYER-037).
- BOM handled (Subs.parseSrt); binary-search/look-back cue lookup is correct (SL-1 maxEnds); SubSync clock guards are thorough; cue boundaries `s <= p < e`; zero-length cues dropped at parse time (Subs.bs:49).
- Track switch: Direct Play switches in place with position kept; otherwise restartAt(m.video.position). A text-subtitle switch never restarts the stream; an image (PGS/VobSub/DVB) switch does.
- Subtitle download failure: piece -> whole -> keep/failed/burn-in with retries and toasts (Playback.cueStep, PlayerScreen.bs:1500-1550); only the HTTP >= 400 mapping is wrong (PLAYER-002).
- No Chr/Asc char-code conversion except BOM and ASCII digits; no Len-based wrap; width measured with Label.boundingRect (no byte-vs-char bug found).
- Persistence: audio -> Prefs.setSeriesAudioLang(language), subtitles -> setSeriesSubLang(language), 'off' remembered; both store the language only (PLAYER-005).

## 2. Selection logic and codec notes (worker C)

- Direct-play audio list (Playback.bs:16-23): aac, mp3, flac always; eac3/ac3 when canDecodeAudio; dts/dca only with Settings -> DTS passthrough ON and the device reporting DTS. TrueHD, DTS (default off), Opus, Vorbis, PCM, ALAC are converted by the server (video copied). Lossless/object audio is lost for TrueHD and DTS-HD (PLAYER-032, PLAYER-033).
- Surround detection uses canDecodeAudio only (DeviceCaps.bs:24-27) and the Prefs.audioChannels cap; the HDMI sink's channels are not checked.

## 3. Script results, exactly as reported by the scripts (re-run by consolidator)

### 3.1 Language-code replay: c_scripts/lang_match.py (exit 0)

```
variant -> track 'ron' found? / sameLanguage(var,'ron') / codes_of
ro        audioIn=ron   sameLang(v,'ron')=True  sameLang(v,'eng')=False codes=['rum', 'ron', 'rom', 'ro', 'mol', 'romanian', 'română', 'romana']
ron       audioIn=ron   sameLang(v,'ron')=True  sameLang(v,'eng')=False codes=['rum', 'ron', 'rom', 'ro', 'mol', 'romanian', 'română', 'romana']
rum       audioIn=ron   sameLang(v,'ron')=True  sameLang(v,'eng')=False codes=['rum', 'ron', 'rom', 'ro', 'mol', 'romanian', 'română', 'romana']
ro-RO     audioIn=None  sameLang(v,'ron')=False sameLang(v,'eng')=False codes=['ro-ro']
ro_RO     audioIn=None  sameLang(v,'ron')=False sameLang(v,'eng')=False codes=['ro_ro']
RO        audioIn=ron   sameLang(v,'ron')=True  sameLang(v,'eng')=False codes=['rum', 'ron', 'rom', 'ro', 'mol', 'romanian', 'română', 'romana']
Romanian  audioIn=ron   sameLang(v,'ron')=True  sameLang(v,'eng')=False codes=['rum', 'ron', 'rom', 'ro', 'mol', 'romanian', 'română', 'romana']
en        audioIn=eng   sameLang(v,'ron')=False sameLang(v,'eng')=True  codes=['eng', 'en']
eng       audioIn=eng   sameLang(v,'ron')=False sameLang(v,'eng')=True  codes=['eng', 'en']
en-US     audioIn=None  sameLang(v,'ron')=False sameLang(v,'eng')=False codes=['en-us']
en-GB     audioIn=None  sameLang(v,'ron')=False sameLang(v,'eng')=False codes=['en-gb']
en_US     audioIn=None  sameLang(v,'ron')=False sameLang(v,'eng')=False codes=['en_us']
eng-US    audioIn=None  sameLang(v,'ron')=False sameLang(v,'eng')=False codes=['eng-us']
track-side regional tags (server Language field) vs wanted 'ro'/'en':
  track=ro-RO  wanted=ro     match=None
  track=en-US  wanted=en     match=None
  track=en-GB  wanted=eng    match=None
  track=ron    wanted=ro-RO  match=None
  track=rum    wanted=ro     match=rum
Bazarr.sameLanguage result-lang vs code2:  [('ro', 'ro', True), ('ron', 'ro', False), ('rum', 'ro', False), ('ro-RO', 'ro', True), ('en:hi', 'en', True), ('eng', 'en', False), ('pt-BR', 'pb', False)]
```

Reading: ro, ron, rum, RO, Romanian, en, eng match; ro-RO, ro_RO, en-US, en-GB, en_US, eng-US do not (PLAYER-003). Bazarr.sameLanguage fails ron/rum/eng against code2 (PLAYER-022).

### 3.2 SRT/text replay: c_scripts/parse_srt.py (exit 0)

```
'<i>Ce faci?</i>' -> 'Ce faci?'
'{\\an8}Sus' -> 'Sus'
'{MUSIC PLAYING}' -> ''
'{door slams} Hei!' -> 'Hei!'
'I <3 you > all' -> 'I  all'
'3 < 5 și 7 > 4' -> '3  4'
'Tom &amp; Jerry' -> 'Tom &amp; Jerry'
'a &lt;b&gt; &nbsp; c' -> 'a &lt;b&gt; &nbsp; c'
'{\\k25}ka{\\k30}ra' -> 'kara'
'Dialog\\NSecond line (ASS \\N literal)' -> 'Dialog\\NSecond line (ASS \\N literal)'
'Ștefan Țepeș, Ăăă Îî Ââ ș ț ş ţ' -> 'Ștefan Țepeș, Ăăă Îî Ââ ș ț ş ţ'
BOM char code after utf-8 decode: 65279 (Asc()=65279 check ok only if Roku decodes UTF-8 before Asc)
```

Reading: `{MUSIC PLAYING}` -> empty and `I <3 you > all` -> `I  all` (PLAYER-007); entities untouched (PLAYER-008); literal `\N` untouched (PLAYER-059); diacritics survive the parser; BOM code 65279 (the script notes `Asc()=65279` holds only if Roku decodes UTF-8 before Asc).

### 3.3 Font cmap check: c_scripts/font_cmap.py (exit 0)

```
Inter-Regular.ttf {'ă U+0103': True, 'â U+00E2': True, 'î U+00EE': True, 'ș U+0219': True, 'ț U+021B': True, 'Ă U+0102': True, 'Â U+00C2': True, 'Î U+00CE': True, 'Ș U+0218': True, 'Ț U+021A': True, 'ş U+015F': True, 'ţ U+0163': True, 'Ş U+015E': True, 'Ţ U+0162': True}
Inter-Medium.ttf {'ă U+0103': True, 'â U+00E2': True, 'î U+00EE': True, 'ș U+0219': True, 'ț U+021B': True, 'Ă U+0102': True, 'Â U+00C2': True, 'Î U+00CE': True, 'Ș U+0218': True, 'Ț U+021A': True, 'ş U+015F': True, 'ţ U+0163': True, 'Ş U+015E': True, 'Ţ U+0162': True}
Inter-Bold.ttf {'ă U+0103': True, 'â U+00E2': True, 'î U+00EE': True, 'ș U+0219': True, 'ț U+021B': True, 'Ă U+0102': True, 'Â U+00C2': True, 'Î U+00CE': True, 'Ș U+0218': True, 'Ț U+021A': True, 'ş U+015F': True, 'ţ U+0163': True, 'Ş U+015E': True, 'Ţ U+0162': True}
```

Reading: all 14 Romanian characters are present in the bundled Inter Regular/Medium/Bold. **This does not describe the Roku system font** (`font:MediumSystemFontFile`, Subs.bs:167), which is what subtitles use (PLAYER-036). The worker states the script uses its own cmap reader (fontTools not installed).

## 4. Findings in this area

| Final ID | Title | Severity | Status | Verified |
|---|---|---|---|---|
| PLAYER-003 | Regional/underscore language tags (ro-RO, en-US, en-GB) are not normalised; no test covers them | P3 | confirmed | yes |
| PLAYER-004 | Commentary detection is label-substring only; Romanian and audio-description tracks are not skipped | P3 | confirmed | yes |
| PLAYER-005 | Subtitle language pick ignores forced / SDH when several tracks share a language | P3 | confirmed | yes |
| PLAYER-007 | {...} and <...> stripping removes real text from subtitles | P3 | confirmed | yes |
| PLAYER-008 | HTML entities in subtitles are not decoded | P3 | confirmed | yes |
| PLAYER-022 | Bazarr.sameLanguage comment claims 3-letter support that the code lacks | P4 | confirmed | no |
| PLAYER-036 | Romanian comma-below glyphs in drawn subtitles depend on the Roku system font | P3 | risk | yes |
| PLAYER-037 | In-place audio switch maps by list position and verifies against its own choice | P3 | risk | no |
| PLAYER-038 | Session subtitle cache uses ReadAsciiFile/WriteAsciiFile on UTF-8 text | P3 | risk | partly |
| PLAYER-039 | Legacy Romanian encodings (Windows-1250 / ISO-8859-2) rely entirely on the server; no test | P3 | risk | no |
| PLAYER-052 | Subtitle wrap: over-wide word and no line cap; UCase for Small Caps may not upper-case Romanian letters on firmware | P4 | risk | no |
| PLAYER-059 | ASS/SSA styling, positioning and karaoke are lost (server converts to plain SRT) | P4 | enhancement | no |

## 5. Not evaluated

Subtitle sync internals (SubSync), BIF, Bazarr beyond language matching and subtitle search were only skimmed by worker A; no on-device rendering of any subtitle (Romanian diacritics, sizes, Small Caps `UCase`) was possible.
