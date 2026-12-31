# Diagnostics and reporting a problem

[Documentation](README.md) › Diagnostics and reporting a problem

Cove has two places that show what is going on: the **Diagnostics** page and **Playback Info**. A photo of each is often enough.

## The Diagnostics page

Open **Settings → About → Diagnostics**. Up and Down scroll, Rewind and Fast Forward move a page, OK reads the log again, Back closes.

| Section | Rows |
|---|---|
| Cove | Version, with the build number |
| This Roku | Model, Roku OS, Display (mode and HDR types), Network, Memory, Registry (free storage for settings) |
| Server | Server (type, version, name), Address, Where (home network or internet), Signed In As, Profile |
| Playback | Last Play, Play Method, then the Playback Info rows of the last title |
| Recent log | The last 60 `Cove:` log lines, oldest first |

- **Last Play** says "Nothing played since Cove started" until a video has started. A title that failed before its first picture isn't shown there,
  so send the log for it.
- The log is kept in memory. Open Diagnostics soon after the problem, without restarting Cove.

## Playback Info

**During playback:** press **✱** and choose **Show Playback Info**. Choose **Hide Playback Info** to close it.

**On a film's or episode's page:** **⋯ More → Playback Info** lists the file and all its tracks before you play.
The file's path is shown only to server administrators whose profile has no rating limit, as in **About** on the same page.

A row shows only when there is something to say. Many need the server to report on its conversion.

### General and video rows

| Row | What it says |
|---|---|
| Title | What is playing |
| Play method | Direct play (the file itself), Direct stream (repackaged) or Transcode (converted), with the stream type |
| Quality cap | The highest quality you allow |
| Reason | Why the server sends a stream instead of the file |
| Container | The file's type, size and bitrate |
| Source video | The file's video: format, size in pixels, HDR, bitrate |
| Subtitles | The chosen track, or Off. "(burned in)" means it is part of the picture |
| Server video | "copied", or the format the server converts to |
| Stream bitrate | The bitrate of the server's stream |
| Encoder speed | How fast the server converts, in frames per second |
| Converted | How much of the title the server has done |
| Roku decodes | The video and audio formats the Roku's player reports |
| Indicated | The bitrate the stream declares |
| Network | The speed the Roku measures |
| Buffer | "underrun" when the Roku ran out of video |
| Segment | The size and bitrate of the current piece of the stream |
| Position | Position, length and the player's state |
| Speed | Only when it isn't normal |

### Audio rows

| Row | What it says |
|---|---|
| Source audio | The file's track, as the server describes it |
| Audio requested | Your setting and what Cove asked the server for |
| Audio delivered | What the server says it sends. "The original track (direct play)", or "Unknown (not reported)" when it doesn't say |
| Processing | Audio and Video, each: direct, copy, server conversion (audio), transcode (video) or unknown |
| Audio reason | Why Cove decided this |
| Audio device | The output the Roku reports. "Physical Speakers" is always Unknown, because a Roku app can't tell |

A **Server audio** row can appear instead when there is no audio decision to show.
See [Audio management](audio-management.md#playback-info) for more.

## The debug console

The Diagnostics page shows 60 lines. For more, read the Roku's debug console from a computer on the same network, on a Roku with developer mode on:

```sh
telnet <roku-ip> 8085
```

1. Connect.
2. Repeat the steps that cause the problem.
3. Copy the text from just before the problem to just after it.

It shows Cove's `Cove:` lines, BrightScript errors and crashes.

## What to send

Open an issue at <https://github.com/ldoctoru/cove-roku/issues> with:

1. **What happened:** what you did, what you expected, what you saw, and the exact message.
2. **Versions:** Cove, the Roku model and Roku OS, and the server type and version. All are at the top of Diagnostics.
3. **When:** every time or sometimes, one title or many, and whether the server is at home or over the internet.
4. **For playback:** a photo of Playback Info during the problem, or the Playback section of Diagnostics after it.
5. **For sound:** your TV, soundbar or receiver, how it is connected, and your **Settings → Playback → Audio** choices.
6. **The log:** a photo of the log lines, or the text from the debug console.
7. **A comparison, if you can:** does the same title play in the server's web player?

### Check before you post

Cove hides access tokens, API keys, passwords and sign-in headers in its log. Look anyway before you post, because an issue is public, and Cove **doesn't**
hide these:

- your server's name and address, and the Roku's IP address. The Diagnostics page shows them in its Server and This Roku sections. The log lines for
  finding servers and loading Home don't hold them, but a few others still can, such as switching profiles or the live connection;
- your user name and profile;
- the titles you opened or played, and, for an administrator, the file's path in Playback Info and About on a title's page.

Cover or delete what you don't want to share. Never send a password, a PIN or a token.

**Security problems** don't go in a public issue. Report them privately, as the [Security Policy](../SECURITY.md) describes.
