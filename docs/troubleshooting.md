# Troubleshooting

[Documentation](README.md) › Troubleshooting

Find what you see, then try the steps in order. Notes marked **Not verified on a device** come from reading the code or the server's
documentation, not from a test on a Roku.

**Playback:**
[Invalid or corrupt playlist](#invalid-or-corrupt-playlist) ·
[Unsupported AAC stream](#unsupported-aac-stream) ·
[Endless loading](#the-loading-ring-doesnt-end) ·
[The server refuses to start it](#the-server-refuses-to-start-a-title) ·
[The server converts the video](#the-server-converts-the-video-and-you-didnt-expect-it) ·
[MKV files](#mkv-files-behave-differently-from-other-files)

**Audio and subtitles:**
[Quiet voices, stereo or surround](#voices-are-too-quiet-or-surround-is-wrong) ·
[Wrong audio language](#the-wrong-audio-track-starts) ·
[Wrong or no subtitles](#the-wrong-subtitles-start-or-none) ·
[Picture worse with subtitles](#the-picture-gets-worse-when-subtitles-are-on) ·
[Subtitles don't load](#subtitles-couldnt-be-loaded) ·
[Wrong characters](#romanian-letters-look-wrong) ·
[Bazarr](#bazarr-doesnt-work)

**Sign-in and servers:**
[No server found](#no-server-found) ·
[Sign-in fails](#sign-in-fails-or-has-expired) ·
[Not encrypted](#this-connection-isnt-encrypted) ·
[PIN](#a-pin-is-refused-or-forgotten)

## First steps for any playback problem

1. Check your version in **Settings → About**. Several problems below were fixed in 1.24.1, 1.24.2 and 1.25.0. See [Install and update](install.md#update).
2. Play the title until the problem shows. If it plays at all, press **✱** and choose **Show Playback Info**.
3. If you need help, follow [What to send](diagnostics.md#what-to-send) right after the problem, before the log lines scroll away.

## Playback

### Invalid or corrupt playlist

**What you see:** "This video can't be played on this Roku", with "invalid or corrupt playlist" and `(-3)`.

**Likely cause:** the film is H.264 at level 5.0 or 5.1, and the server sent it as a stream without converting the video. A Roku Streambar
refused every such stream, although it plays the same files directly.

**What to do:**

1. On **Jellyfin**, use Cove 1.24.1 or later and Jellyfin 10.10 or later. The server then converts the video of H.264 films above level 4.2
   when it has to send them as a stream.
2. Turn off **Settings → Playback → Start MKV Files as a Stream**, so the Roku gets the file itself. This doesn't help when the audio has to
   be converted, because then the server makes a stream anyway.
3. On **Emby**, try step 2. The Jellyfin fix doesn't apply to Emby, and this case is **not verified on a device** with an Emby server.

**What to send:** the server type and version, whether Start MKV Files as a Stream is on, and the log. The line for the film's start names the
video level (`level 50` means 5.0).

### Unsupported AAC stream

**What you see:** playback stops with "Unsupported AAC stream".

**Likely cause:** the film's audio is AAC Main, a kind of AAC the Roku can't decode.

**What to do:**

1. Update to Cove 1.24.1 or later: the server then converts this audio.
2. Keep **Settings → Playback → Audio Compatibility Fallback** on (added in 1.25.0). When the Roku can't decode a track, Cove asks the server to
   convert only the audio first. You see "Converting the audio after a playback error".
3. Check that your server account is allowed to convert audio.

**What to send:** the log, which names the audio profile when the server knows it, and the **Source audio** and **Audio reason** rows of
[Playback Info](diagnostics.md#playback-info).

### The loading ring doesn't end

**What you see:** the video keeps loading, at the start or in the middle.

**Likely cause:** the server is slow or out of reach, or the stream stopped arriving.

**What Cove does by itself:**

- **At the start:** after 45 seconds it asks the server for a converted stream once. If that doesn't start either, it shows an error with **Try Again**.
- **In the middle (1.24.2 or later):** after about 90 seconds without progress it retries. If the retries fail, it shows an error instead of loading
  forever. Each retry can take as long again.

**What to do:**

1. Wait for the error. If **Choose quality** is offered, pick a lower quality. Otherwise choose **Try Again**.
2. Check that the server is up and that another app can play the same title.
3. For a server over the internet, lower **Settings → Playback → Start With → Internet**.

**Not verified on a device:** how the Roku behaves when the connection drops without an error.

**What to send:** how long you waited, whether it was at the start or in the middle, whether the server is at home or over the internet, and the log.

### The server refuses to start a title

| Message | What it means | What to do |
|---|---|---|
| This profile isn't allowed to play it (403) | Your server account lacks a right | Ask the server's administrator |
| The video wasn't found on the server (404) | The server no longer finds the title | Check the file and scan the library |
| The server is getting too many requests (429) | The server is limiting requests | Wait a moment, then Try Again |
| The server can't be reached right now (502, 504) | Something in front of the server can't reach it | Check the server and any reverse proxy |
| The server is busy or starting up (503) | The server isn't ready | Wait a moment, then Try Again |
| The server ran into a problem (another 5xx) | An error on the server | Look in the server's own log |

These messages are in 1.24.1 and later.

### The server converts the video and you didn't expect it

**What you see:** the picture looks softer, HDR is missing, or the server is under load.

**Find the cause:** press **✱** during playback, choose **Show Playback Info** and read **Play method**, **Reason** and **Processing**.

| Playback Info | What it means | What to do |
|---|---|---|
| Processing says "Video: copy" | The video is **not** converted. The server only repackages it, or converts the audio | Nothing |
| Reason: Start MKV Files as a Stream (setting) | Cove asked for a stream because the file is MKV | Normal. See [MKV files](#mkv-files-behave-differently-from-other-files) |
| Reason: Playback error on this Roku (converted retry) | The first try failed, so Cove asked for a converted stream | Send the log. It has the first error |
| Reason: Video codec not supported, or a similar reason | The server says the Roku can't take this format | Expected for formats Cove doesn't ask for, such as AV1, VP9 and 10-bit H.264 |
| Subtitles says "(burned in)" | A picture subtitle is being added to the video | Pick a text subtitle or Off |
| Quality cap shows a bitrate | The quality you chose is below the file's | Raise **Start With**, or the quality in the player |

HDR and Dolby Vision that your Roku and TV can't show are also converted. **Settings → About → Diagnostics → Display** lists what the Roku reports.

**What to send:** a photo of Playback Info.

### MKV files behave differently from other files

**What you see:** Playback Info says the file is a stream, or seeking far takes a second or two longer.

**Cause:** **Settings → Playback → Start MKV Files as a Stream** is on by default. The server repackages the file and copies the video, so it
starts faster. HDR10 is kept. The setting's own note says that Dolby Vision plays as HDR10.

**What to do:** turn the setting off if your server struggles, or to test whether a problem comes from the stream. MKV files may then take several
seconds longer to start.

**Not verified on a device:** whether HDR10+ and Dolby Vision extra data survive the repackaging.

## Audio and subtitles

### Voices are too quiet, or surround is wrong

| You have | Try in Settings → Playback → Audio |
|---|---|
| TV speakers, voices too quiet | **Audio Output**: Stereo 2.0, and **Prefer Native Stereo Track**: On |
| A stereo soundbar | **Audio Output**: Stereo 2.0 |
| A 5.1 receiver, and 7.1 tracks fail | **Audio Output**: Surround 5.1 |
| A receiver that takes DTS | **DTS Passthrough**: On. It is dimmed when the Roku reports no DTS decoder |
| A server too weak to convert audio, or an account that isn't allowed to | **Stereo Processing**: Prefer Device |

Cove has no night mode or dialogue enhancement. [Audio management](audio-management.md) explains the choices and their limits.

**Not verified on a device:** the audio settings added in 1.25.0. The [checklist](audio-management.md#check-on-a-real-device) lists what still
needs a test.

**What to send:** your equipment (TV, soundbar or receiver, and how it is connected) and a photo of the audio rows in Playback Info.

### The wrong audio track starts

**Likely causes and what to do:**

- **A language tag with a region**, such as `ro-RO` or `en-US`. Before 1.24.2 these weren't matched to their language. Update.
- **A commentary or audio description track started.** Cove recognises them only by name. 1.24.2 added Romanian names and audio description. If the
  track's name doesn't say what it is, rename it on the server.
- **You chose another language for this series before.** Cove remembers it for each series. Pick the right track once in the player.
- **Your server account has its own audio language.** Check the playback settings in the server's web app.

**What to send:** the names and languages of the audio tracks. On the title's page, **⋯ More → Playback Info** lists them.

### The wrong subtitles start, or none

**What to do:**

1. In **Settings → Subtitles**, check **Always Load My Subtitle Language** and **Language**. Until you set them in Cove, they follow your server account.
2. If the subtitles are tagged `ro-RO`, `en-GB` or similar, use 1.24.2 or later. `ro`, `ron` and `rum` all count as Romanian.
3. If a file has several tracks in your language, Cove 1.24.2 or later starts the full one first, then the one for the hearing impaired, and a forced one last.
4. If you once turned subtitles off or chose another language for a series, Cove remembers that. Pick the right track again.
5. If subtitles start although you didn't ask for them, look at the Roku's own captions setting. With the Roku's captions On, titles start with subtitles.

**What to send:** the subtitle rows of **⋯ More → Playback Info**, and what your two settings say.

### The picture gets worse when subtitles are on

**Cause:** there are two kinds of subtitles.

- **Text** (SRT, ASS, VTT and others): Cove draws them. The video isn't touched.
- **Picture** (PGS, VobSub, DVB): the server has to add them to the video, so it converts the whole video. An HDR or 4K film then comes out as 1080p
  without HDR.

**What to do:** choose a text subtitle. From 1.24.3 the Subtitles menu tells you when a track converts the video. If the file has no text subtitle, use
**Search for Subtitles...** in the player's Subtitles menu, or [Bazarr](#bazarr-doesnt-work).

If playback fails with a picture subtitle, the error offers **Play Without Subtitles**.

### Subtitles couldn't be loaded

**What you see:** "Subtitles couldn't be loaded" or "The rest of the subtitles couldn't be loaded". The film plays on.

**Likely cause:** the server was busy, the sign-in was refused, or the subtitle file is missing.

**What to do:** pick the same track again in the Subtitles menu. If it keeps failing, check that the file still exists on the server.

**"The subtitles couldn't load as text. Adding them to the picture..."** means that the server can't send that track as text, so it converts the video instead.

**What to send:** the log. It has the server's answer for the subtitle.

### Romanian letters look wrong

**What you see:** boxes or wrong characters instead of ă, â, î, ș, ț.

**Possible causes, neither verified on a device:**

- The file uses an old encoding (Windows-1250 or ISO-8859-2) and the server didn't recognise it. Cove shows the text the server sends. Try a copy of
  the file saved as UTF-8.
- The Roku's caption font lacks ș and ț. Cove draws subtitles with the Roku's font.

**What to send:** a photo, your Roku model and OS, and whether the same file looks right in the server's web player.

### Bazarr doesn't work

Set it up in **Settings → Connect → Bazarr**, then use **Test Connection**.

| Message | What to do |
|---|---|
| Bazarr needs an https:// address | Plain `http://` isn't accepted. Give Bazarr an https address |
| Bazarr login failed | Check the user name and password. In Bazarr, Settings → General → Security → Authentication must be **Basic** |
| Can't reach Bazarr | Check the address and the network |
| Bazarr can't find this title, or hasn't indexed this subtitle (404) | Refresh the title in Bazarr, then try again |
| Bazarr's subtitle providers didn't answer within a minute | Try again later |
| Bazarr couldn't translate it (502) | Check the translator in Bazarr's settings |

- **Subtitles (Bazarr)** shows only for films and episodes, and only when Bazarr is set up.
- A new subtitle joins the list once your media server has added it.
- If results in Romanian or English are missing, use 1.24.2 or later. Earlier versions left out some language codes.

## Sign-in and servers

### No server found

**What you see:** "No servers found on your network. Enter the address instead."

**Likely cause:** Cove asks once on the local network and listens for two seconds. A server on another network, or one that doesn't answer the search
(UDP port 7359), isn't found.

**What to do:**

1. Choose **Search Again**.
2. Choose **Enter Address...** and type it, for example `192.168.1.20:8096`. Without `https://` or `http://`, Cove tries https first, then http.
3. Check that a phone or computer on the same network can open that address.

### Sign-in fails or has expired

| Message | What to do |
|---|---|
| Wrong username or password | Try the same details in the server's web app |
| Quick Connect isn't available on this server | Sign in with a password, or ask the administrator. Quick Connect is for Jellyfin only |
| The Quick Connect code expired | Choose Quick Connect again. A code lasts up to 10 minutes |
| Your sign-in has expired. Please sign in again | Sign in again. The server no longer accepts the saved sign-in |
| Sign-in failed. No connection to the server | Check that the server is running and that the address is right |

To approve a Quick Connect code, open **Settings → Quick Connect** in another Jellyfin app where you're signed in.

If the registry is almost full, a new sign-in may not be saved. **Settings → About → Diagnostics → Registry** then says "low".

### This connection isn't encrypted

**Cause:** the server uses plain http and isn't on your home network, so others on the way could read your password.

**What to do:** use the server's https address if it has one. On a home network, plain http is common, and Cove only marks the server "Not encrypted".

### A PIN is refused or forgotten

- **"Too many tries":** after every 3 wrong PINs in a row Cove makes you wait: 30 seconds, then 1, 5 and 15 minutes. **Reset All Settings** doesn't shorten this.
- **"Set a PIN on a parent profile first":** a rating limit can only be changed with the PIN of a profile that has no limit.
- **A forgotten PIN:** Cove can't show it, and changing or removing it asks for the current one. Removing Cove from the Roku deletes all PINs, but also every
  server, sign-in, profile and setting.

**What to send:** the exact message. Never send the PIN.

## Still stuck?

See [What to send](diagnostics.md#what-to-send).
