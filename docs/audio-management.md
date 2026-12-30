# Audio management

How Cove decides which audio track plays, whether the server converts it, and what Playback Info can and can't tell you.
The settings are in **Settings → Playback → Audio**.

## Settings

| Setting | Choices (default first) | Kept for | Registry key |
|---|---|---|---|
| Audio Output | Auto, Stereo 2.0, Surround 5.1, Surround 7.1 | this Roku | `audioChannels` = `auto`, `2`, `6`, `8` (as before) |
| Stereo Processing | Auto, Prefer Device, Prefer Server | this Roku | `stereoProcessing` = `auto`, `device`, `server` |
| Prefer Native Stereo Track | Off, On | the profile | `nativeStereo` |
| Audio Compatibility Fallback | On, Off | this Roku | `audioFallback` |
| Preferred Audio | Automatic, AAC, AC3, E-AC3 | this Roku | `audioCodec` (as before) |
| DTS Passthrough | Off, On | this Roku | `dtsPassthrough` (as before) |

Saved values keep working. A value Cove doesn't know counts as the default. Nothing is reset or renamed.

- **Audio Output** is a limit. A track with fewer channels stays as it is; nothing is mixed up to more channels.
- **Stereo Processing** says who mixes surround down to stereo:
  - *Auto*: the server when Audio Output is Stereo 2.0; otherwise nothing changes.
  - *Prefer Device*: the Roku, TV or soundbar gets the original track and mixes it. A track the Roku can't play is
    converted by the server, to stereo when Audio Output is Stereo 2.0.
  - *Prefer Server*: the server sends stereo, also with Audio Output on Auto. With Surround 5.1 or 7.1 chosen the setting
    has no effect and its row is dimmed.
- **Prefer Native Stereo Track** starts the file's own stereo track of the *same language* when stereo is what you will
  hear (Stereo 2.0, Prefer Server, or Auto on a Roku that reports "Stereo").
- **Audio Compatibility Fallback** converts only the audio when the Roku can't decode a track, before the video is
  converted too.

## How a title's audio is decided

`source/AudioPolicy.bs` makes one decision per playback session. The request, the stream URL, the in-place track switch and
Playback Info all use it.

```mermaid
flowchart TD
    A[Start, or another track picked] --> B{Picked by hand?}
    B -- yes --> F[That track]
    B -- no --> C[Series language, track remembered by the server,<br/>account language, file default; never a commentary]
    C --> D{Prefer Native Stereo Track on<br/>and stereo wanted?}
    D -- yes, same language has one --> E[Its native stereo track]
    D -- no --> F
    E --> G
    F --> G{Real stereo wanted<br/>and the track has more than 2 channels?}
    G -- yes --> H[New server stream: AAC stereo,<br/>no audio copy, video may be copied]
    G -- no --> I{Direct Play and<br/>within the limit?}
    I -- yes --> J[The file itself; another track<br/>is switched in place]
    I -- no --> K[Server stream: copy what fits the device profile,<br/>convert the rest]
    H --> L{The Roku can't<br/>decode the audio?}
    J --> L
    K --> L
    L -- first time --> M[Audio in another codec, video may be copied]
    M -- fails again --> N[AAC stereo, video may be copied]
    N -- fails again --> O[The usual converted retry,<br/>then the error panel]
```

Which track starts, in this order: a track picked by hand; the series' language or the track the server remembers for the
title; the account's language; never a commentary or audio description on its own; then the native stereo track (when on),
a codec the Roku plays, the bitrate, and the file's default. The language never changes for the sake of a stereo track, and
a surround track picked by hand is mixed down, not replaced.

**Auto** uses the Roku's own report (`GetAudioOutputChannel`: "Stereo" or "5.1 surround"), read again at every start. It
describes the output selected on the Roku, not your speakers. So on Auto it never forces a conversion: it is shown in
Playback Info and used only by Prefer Native Stereo Track.

**The fallback** starts only when the Roku's error text says that it couldn't decode the audio ("Unsupported AAC",
"Unsupported audio", "audio decoder"). Network errors, other errors and silence don't start it. It makes at most two extra
requests per title and track, keeps the position, pause, subtitle and track, and is forgotten when the player closes. A
step that would repeat the last request is skipped.

## What each server is asked for

"Stereo" below means Audio Output Stereo 2.0 (unless Prefer Device), or Prefer Server on Auto, with a track of more than two
channels. In every case the video may still be copied, so HDR, resolution and frame rate stay.

### Jellyfin

| Case | PlaybackInfo | Stream URL |
|---|---|---|
| Auto | as before; stream profile `MaxAudioChannels` 8 when E-AC3 comes first (keeps E-AC3 7.1), else 6 | as the server wrote it |
| Surround 5.1 / 7.1 | as before: profile `MaxAudioChannels` and `AudioChannels` condition 6 / 8 | as the server wrote it |
| Stereo, track with more channels | body `MaxAudioChannels: 2`, `AllowAudioStreamCopy: false`; profile limit 2, AAC first; query `EnableDirectPlay=false`, `AllowVideoStreamCopy=true` | `AllowAudioStreamCopy=false`, `AudioChannels`, `MaxAudioChannels` and `TranscodingMaxAudioChannels` = 2, `AudioBitrate=256000`, `AudioSampleRate=48000` |
| Stereo, stereo or mono track | body `MaxAudioChannels: 2`, profile limit 2 | as the server wrote it (copied) |
| Fallback step 1 | another codec, at most 5.1, no audio copy | `AllowAudioStreamCopy=false` |
| Fallback step 2 | as Stereo, AAC only | as Stereo |

### Emby

| Case | PlaybackInfo | Stream URL |
|---|---|---|
| Auto | as before; stream profile `MaxAudioChannels` 6 | as the server wrote it |
| Surround 5.1 / 7.1 | as before: profile limits 6 / 8 | as the server wrote it |
| Stereo, track with more channels | same as Jellyfin | `AllowAudioStreamCopy=false`, `AudioChannels` and `MaxAudioChannels` = 2, `AudioBitrate=256000`, `AudioSampleRate=48000`; `TranscodingMaxAudioChannels` only when Emby wrote it itself |
| Stereo, stereo or mono track | body `MaxAudioChannels: 2`, profile limit 2 | as the server wrote it (copied) |
| Fallback steps | same as Jellyfin | same as Jellyfin, with the Emby parameters above |

The conversion uses AAC unless Preferred Audio names another codec the Roku plays. The source's own codec is left out of the
list (except AAC), so a server that ignores the copy flag still can't copy the surround track under that codec.

Not verified on a server:

- Emby: whether the stream URL honours `AllowAudioStreamCopy` (it is documented for PlaybackInfo, and Cove already sent it
  in the URL after a decoder error); whether Direct Play decisions honour an `AudioChannels` condition without a codec.
  Cove doesn't rely on either alone.
- Both: the audio bitrate that really comes out. The server may choose a lower one.

## Playback Info

| Row | Where it comes from |
|---|---|
| Source audio | the file's track, as the server describes it |
| Audio requested | your settings and what Cove asked for; "server's limit" is what the server wrote into its own stream URL |
| Audio delivered | the server's report about the running conversion (`TranscodingInfo`), else "Unknown (not reported)" |
| Processing | the same report: copy, server conversion / transcode, or unknown |
| Audio reason | why Cove decided this |
| Audio device | Reported Output: the Roku's answer. Physical Speakers: always Unknown, no Roku API tells |

A requested value is never shown as a delivered one. In Direct Play the server sends the file unchanged, so the delivered
track is the source track; how the Roku or your equipment mixes it isn't known.

The log (Settings → About → Diagnostics) has one line per start: `Cove: audio policy track 1 truehd 8ch eng -> aac 2ch (...)`.

## Examples

| You have | Audio Output | Stereo Processing | Also |
|---|---|---|---|
| TV speakers, voices too quiet | Stereo 2.0 | Auto | Prefer Native Stereo Track: On |
| Stereo soundbar | Stereo 2.0 | Auto, or Prefer Device if the soundbar mixes well | |
| 5.1 receiver or soundbar | Auto, or Surround 5.1 if 7.1 tracks fail | Auto | DTS Passthrough if the receiver takes DTS |
| 7.1 receiver | Auto or Surround 7.1 | Auto | DTS Passthrough if the receiver takes DTS |
| A server too weak to convert | Auto, or Stereo 2.0 with Prefer Device | Prefer Device | |

**Quiet viewing at night.** Cove has no night mode. Three things help:

1. The Roku's or TV's own volume and night / speech modes, where your model has them (press * during playback or look in the
   Roku's settings). Cove can neither read nor change them.
2. Stereo 2.0 with a **Jellyfin** server whose administrator chose the `NightmodeDialogue` algorithm for stereo downmix in
   the server's Transcoding settings. It favours the centre channel, where the dialogue is. It applies to every user and
   app of that server, only when the server converts surround to stereo. Cove doesn't change it.
3. On **Emby** we found no documented downmix choice, neither per request nor for the server.

## Limits

- Stereo from the server needs the right to convert audio on the server. An account without it can't play a surround track
  with Stereo 2.0; choose Prefer Device there.
- When neither the item's details nor the server's answer tells the channel count, Cove doesn't force anything: the limit
  goes along in the request and the server applies it.
- 5.1 and 7.1 limits rely on the server applying the device profile, as before.
- Seeking and starting may take longer when the server converts the audio.

### Not built, and why

| Wanted | Why not |
|---|---|
| Dialogue enhancement, downmix algorithm or boost per title | Jellyfin has them for the whole server only; none documented for Emby |
| Night mode, dynamic range compression, loudness normalisation | no Roku app API and no request parameter on either server |
| A passthrough switch | the Roku and the equipment decide; an app only chooses the codecs it offers (DTS Passthrough does that) |
| Speaker detection | the Roku reports the selected output, not the speakers |

## Check on a real device

None of this could be tested without a Roku and a server. For each setup play a title with a surround track, open Playback
Info, and check that the server's dashboard shows the same: the audio converted or copied as requested, the video copied.

- [ ] Roku TV speakers, Auto: sound and picture as in v1.24.3
- [ ] Roku TV speakers, Stereo 2.0: voices clear and from both sides, surround effects still there, no crackling
- [ ] Roku player with a stereo TV or soundbar: the same, on Jellyfin and on Emby
- [ ] 5.1 receiver, Auto: Dolby Digital(+) lit on the receiver, voices from the centre, surrounds playing
- [ ] 5.1 receiver, Surround 5.1 with a TrueHD 7.1 title: 5.1, no channel missing
- [ ] 7.1 receiver, Auto with an E-AC3 7.1 title on Jellyfin: still 7.1
- [ ] ARC and eARC: the reported output, and that sound comes back after the TV or receiver was off
- [ ] Private listening (phone app, remote headphones), started before and during a title
- [ ] Equipment without Dolby: sound on every title; the fallback message at most once or twice
- [ ] Switching tracks, playing and paused: stereo to 5.1, 5.1 to stereo, English to Romanian; the position, pause and
      subtitle stay
- [ ] Seek, resume and a 30 minute run with Stereo 2.0: picture and sound together
- [ ] HDR10 and Dolby Vision titles with Stereo 2.0: the TV still switches to HDR
