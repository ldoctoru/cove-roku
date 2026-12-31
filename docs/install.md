# Install and update

[Documentation](README.md) › Install and update

Cove isn't in the Roku Streaming Store yet. You install it as a developer app, which is called sideloading.

## What you need

- **A server the Roku can reach:** Jellyfin 10.8 or later, or Emby Server 4.8 or later. Older servers may work but aren't supported.
- **A Roku player or TV** with a current Roku OS. Cove is developed and tested on a Roku Streambar 9102X with Roku OS 16.
- **A computer** on the same network as the Roku, with a web browser.

What plays in 4K, HDR or Dolby Vision depends on your Roku and TV. Cove asks the Roku what it can play.

## Install

1. **Turn on developer mode** (once). On the Roku remote press **Home** three times, **Up** twice, then **Right, Left, Right, Left, Right**.
   Accept the agreement, set a password and let the Roku restart. It shows its address, for example `http://192.168.1.50`.
2. **Download** `cove-roku.zip` and `SHA256SUMS.txt` from the [latest release](https://github.com/ldoctoru/cove-roku/releases/latest).
3. **Check the download.** In the folder with both files, run `sha256sum -c SHA256SUMS.txt` (on macOS: `shasum -a 256 -c SHA256SUMS.txt`).
   It should say `cove-roku.zip: OK`.
4. **Open the Roku's address** in the browser, `http://<roku-ip>`. Sign in as `rokudev` with the password from step 1.
5. Choose **Upload**, pick the zip and press **Install with zip**. Cove starts.

Cove stays installed until another developer build replaces it.

## First start

Cove looks for servers on your network. Pick one, or enter its address, for example `192.168.1.20:8096` or
`https://media.example.com`. Then sign in with your user name and password, or with Quick Connect on Jellyfin.

If something goes wrong here, see [Sign-in and servers](troubleshooting.md#sign-in-and-servers).

## Check the version

- **Settings → About → Version** shows the version, for example `Cove for Roku 1.24.1007`.
- **Settings → About → Diagnostics → Version** also shows the build number and `sideloaded`.

The third number is the build number, not the patch number of the release. Release `X.Y.0` has a build number from 0 to 999, `X.Y.1`
from 1000 to 1999, `X.Y.2` from 2000 to 2999, and so on. So `1.24.1007` is a build of release 1.24.1.

## Update

Repeat steps 2 to 5 with the new release.

Removing Cove from the Roku deletes everything it stored there: servers, sign-ins, profiles and settings.

## What's New

After an update to a new feature version (1.24 to 1.25, for example), Cove shows a short **What's New** panel once, on Home.
A fix release with the same first two numbers doesn't show it again, and neither does a new install. Press OK or Back to close it.

To read it again, open **Settings → About → What's New**. The full list of changes is in the [changelog](../CHANGELOG.md).
