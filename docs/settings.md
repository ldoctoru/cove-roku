# Settings

[Documentation](README.md) › Settings

Open **Settings** from the profile menu, at the right of the top bar. The rows below are those of version 1.25.0. A dimmed row
doesn't apply right now, for example because of your server type or another setting.

**Kept for** says who a setting applies to:

- **Roku**: every profile on this Roku.
- **Profile**: the profile in use. Each profile has its own value.
- **Profile, server**: the profile in use, on this server.

- [General](#general) · [Home](#home) · [Libraries](#libraries) · [Subtitles](#subtitles) · [Playback](#playback) ·
  [Connect](#connect) · [Profiles](#profiles) · [Remote](#remote) · [About](#about)

## General

| Row | Choices | Default | Kept for |
|---|---|---|---|
| Theme | Monochrome, Navy | Monochrome | Roku |
| Background | Black, Charcoal, Navy, Plum, Graphite | Black | Roku |
| Backdrop style | Dim, Off | Dim | Profile |
| Top Bar | A switch for each entry, and Change Order | Everything on: Search, Favorites, Now Playing, Recently Added and your libraries | Profile, server |
| Dim Watched Posters | On, Off | On | Roku |
| Theme Music | Off, Series, Series and Movies | Off | Profile |

Home and your profile are always in the top bar.

## Home

| Row | Choices | Default | Kept for |
|---|---|---|---|
| Banner Shows | From Home Rows, Newest, Random Picks, Favorites | Newest | Profile |
| Refresh Banner | Only When Home Loads, Every 15 Minutes, Every 30 Minutes, Every Hour | Only When Home Loads | Profile |
| Use the Server's Home Layout | On, Off | Off | Profile, server |
| Card Text | Under Picture, On Picture | Under Picture | Profile |
| Continue Watching, Next Up, My Media, Upcoming Episodes, Favorites | On, Off | On | Profile, server |
| Recently Added, Recently Released | On, Off | Off | Profile, server |
| My Media Libraries | A switch for each library | On | Profile, server |
| Library Rows | A switch for each library | On, except libraries your server account leaves out of Latest | Profile, server |
| Row Order | Pick up a row and move it; Default Order | Cove's order | Profile, server |
| Hide Watched in Recently Added | On, Off | Your server account's setting, otherwise Off | Profile |
| Next Up: Include Rewatching (Jellyfin) | On, Off | Off | Profile |
| Next Up: Shows Watched (Jellyfin) | Any Time, Last Month, Last 3 Months, Last Year | Any Time | Profile |
| Because You Watched | On, Off | Off | Profile, server |
| Rows (for Because You Watched) | 1, 2, 3 | 1 | Profile |
| New Episodes | My Shows, Everything, Off | My Shows | Profile |

With **Use the Server's Home Layout** on, the server decides the rows and their order. The library rows still follow their own switches.

Poster density and banner rotation aren't in Settings. Press **✱** on Home and choose **Customize Home**.

## Libraries

The table lists your libraries. OK on one shows its options below the table.

| Row | Choices | Default | Kept for |
|---|---|---|---|
| Set All Libraries | Show or hide all in the Top Bar, as Rows on Home, or in My Media | | Profile, server |
| Library Order | Pick up a library and move it | The server's order | Profile, server |
| Name | Any text; empty uses the server's name | The server's name | Profile, server |
| Sort By | Name, Recently Added, Release Date, Rating | Name | Profile, server |
| Show | All, Unwatched, Watched | All | Profile, server |
| Show in Top Bar | On, Off | On | Profile, server |
| Row on Home | On, Off | On, unless your server account leaves the library out of Latest | Profile, server |
| Home Row Shows | Latest, Top Rated, Random, A-Z | Latest | Profile, server |
| Show in My Media | On, Off | On | Profile, server |
| Cast & Crew | Normal, Large | Normal | Roku |
| Show Episode Descriptions | On, Off | On | Roku |
| Hide Spoilers for Unwatched Episodes | On, Off | Off | Roku |

**View** and **Open As** always say Grid. They can't be changed.

## Subtitles

Everything on this tab is kept per profile.

| Row | Choices | Default |
|---|---|---|
| Always Load My Subtitle Language | On, Off | Your server account's subtitle mode, otherwise Off |
| Language | English, Romanian, Spanish, French, German, Italian, Portuguese, Dutch, Hungarian, Polish, Russian, Turkish, Greek, Swedish, Norwegian, Danish, Finnish, Czech, Arabic, Hebrew, Japanese, Korean, Chinese | Your server account's subtitle language; otherwise the Roku's caption language while its captions are On; otherwise English |
| Text Size | Roku Setting, Smaller, Small, Normal, Large, Larger | Roku Setting |
| Text Color | Roku Setting, White, Yellow, Light Gray, Black | Roku Setting |
| Shadow | Roku Setting, None, Drop Shadow, Outline, Raised | Roku Setting |
| Background | Roku Setting, Transparent, Semi-transparent, Black | Roku Setting |
| Distance from Bottom | 0%, 5%, 10%, 15%, 20%, 25%, 30% | 10% |
| Restore Defaults | Puts the style rows back | |

**Roku Setting** follows the Roku's own caption style (Roku Settings → Accessibility → Caption style).

A row that follows your server account says so, for example "from your Jellyfin account". Once you change it in Cove, Cove's value is used.

## Playback

Every row is for the whole Roku, except **Prefer Native Stereo Track**, which is per profile.

### Start With

| Row | Choices | Default |
|---|---|---|
| Home Network | Automatic, 40 Mbit/s (4K), 20 Mbit/s (1080p high), 10 Mbit/s (1080p), 6 Mbit/s (720p), 3 Mbit/s | Automatic |
| Internet | The same | 20 Mbit/s (1080p high) |
| Skip Back / Forward | 5, 10, 15, 30 s | 10 s |
| Jump Buttons | 10, 15, 30, 60 s | 30 s |
| Rewind on Resume | Off, 5, 10, 30 s | 5 s |
| Default Speed | 0.5×, 0.75×, Normal (1×), 1.25×, 1.5×, 1.75×, 2× | Normal (1×) |

Cove picks Home Network or Internet from the server's address. The note under the rows says which one your server uses.

### Audio

| Row | Choices | Default |
|---|---|---|
| Audio Output | Auto, Stereo 2.0, Surround 5.1, Surround 7.1 | Auto |
| Stereo Processing | Auto, Prefer Device, Prefer Server | Auto |
| Prefer Native Stereo Track (per profile) | On, Off | Off |
| Preferred Audio | Automatic, AAC; also Dolby Digital (AC3) and Dolby Digital Plus (E-AC3) when the Roku reports them | Automatic |
| DTS Passthrough | On, Off; dimmed when the Roku reports no DTS decoder | Off |
| Audio Compatibility Fallback | On, Off | On |

[Audio management](audio-management.md) explains these, with examples for TV speakers, soundbars and receivers.

### Automatically, Skip and Are You Still Watching?

| Row | Choices | Default |
|---|---|---|
| Play the Next Episode | On, Off | Your server account's setting, otherwise On |
| Up Next Countdown | Off, 5, 10, 15 s | 10 s |
| Intros | Ask (Skip Button), Skip Automatically, Don't Show | Skip Automatically |
| Recaps, Previews, Ads, Credits | The same | Ask (Skip Button) |
| Ask After | Off, 2, 3, 5 Episodes | 3 Episodes |
| Or After Playing | Off, 1, 2, 3 Hours | 2 Hours |

### Cinema Mode and MKV Files

| Row | Choices | Default |
|---|---|---|
| Play Intros Before a Movie | On, Off | Off |
| Start MKV Files as a Stream | On, Off | On |

With **Start MKV Files as a Stream** on, the server repackages MKV files so that they start faster. That doesn't convert the video by itself.
Off plays the file directly. See [Troubleshooting](troubleshooting.md#mkv-files-behave-differently-from-other-files).

## Connect

| Row | What it does | Default | Kept for |
|---|---|---|---|
| Connected To, Sign Out | The current server and profile | | |
| Saved Servers | OK on a server: connect, rename or remove it | | Roku |
| Add Server... | Finds a server or takes an address, then signs in | | Roku |
| Live Connection to the Server | On, Off. Needs Roku OS 16 or later | On | Roku |
| Bazarr | Address, User Name, Password, Test Connection, Remove Bazarr | Not set up | Roku |
| Manage Server | Server info, library scan, scheduled tasks, restart. Only server administrators see it | | |

Bazarr needs an `https://` address and its Basic authentication.

## Profiles

| Row | What it does | Default |
|---|---|---|
| A profile | OK opens its page: Switch to it, PIN, Maximum Rating, Hide Unrated Titles, Sign Out | |
| Ask Who's Watching at Start | On, Off, for this server. Used with 2 or more profiles | On |
| Switch Profile..., Add Profile... | Changes the profile, or signs in another user of this server | |
| Set PIN..., Change PIN..., Remove PIN | A 4-digit PIN for that profile | Off |
| Maximum Rating | Off, G (all ages), PG, PG-13, R | Off |
| Hide Unrated Titles | On, Off. Shown when a Maximum Rating is set | Off |

A rating limit can only be changed with a **parent PIN**: the PIN of a profile that has no limit. Cove's PINs and limits are a household
lock on this Roku. Your server's own parental controls are the stronger protection.

## Remote

No settings: a list of what each remote key does while a video plays, on Home, on other pages and in Settings.

## About

| Row | What it does |
|---|---|
| Version, Source, This Roku | Facts about the app and the device |
| What's New | Shows the notes of this version again |
| Reset All Settings... | Puts settings back to their defaults |
| Diagnostics | Facts and the recent log, see [Diagnostics](diagnostics.md) |

**Reset All Settings** keeps your servers, profiles, PINs and rating limits. Other profiles keep their own personal settings. It also clears the
Bazarr address, user name and password.
