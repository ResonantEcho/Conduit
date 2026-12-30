# Upstream review for the Steam prototype

Source inspection only. No upstream installer or game was run. These observations describe [Vermut 1.2.0 at 3ad9649](https://github.com/Contessafry/Vermut/tree/3ad9649ee0ff88812052af3672992dfa354c1892).

## Steam integration

* [PathManager](https://github.com/Contessafry/Vermut/blob/3ad9649ee0ff88812052af3672992dfa354c1892/Sources/CaskLauncherCore/PathManager.swift#L18-L44) places the default Steam Wine prefix at `~/Library/Application Support/Vermut/bottles/steam/prefix`. Use a separate Conduit prefix for experiments. Wine can change an existing prefix at startup.
* [LibraryCatalog](https://github.com/Contessafry/Vermut/blob/3ad9649ee0ff88812052af3672992dfa354c1892/Sources/CaskLauncherCore/LibraryCatalog.swift#L279-L330) searches `drive_c/Program Files (x86)/Steam` and `drive_c/Program Files/Steam`, then follows `steamapps/libraryfolders.vdf`. A future importer could reuse its KeyValues parser. Check installation state and game files before treating `appmanifest_271590.acf` as a playable installation.
* [SteamRecipe](https://github.com/Contessafry/Vermut/blob/3ad9649ee0ff88812052af3672992dfa354c1892/Sources/CaskLauncherCore/SteamRecipe.swift#L248-L295) runs the initial Steam update with plain `steam.exe` from the client directory. For later launches, test `-applaunch 271590` separately from bootstrap. Omit upstream's [sandbox and verification switches](https://github.com/Contessafry/Vermut/blob/3ad9649ee0ff88812052af3672992dfa354c1892/Sources/CaskLauncherCore/SteamGameLaunch.swift#L22-L40) by default.
* [Engine policy](https://github.com/Contessafry/Vermut/blob/3ad9649ee0ff88812052af3672992dfa354c1892/Sources/CaskLauncherCore/Models.swift#L165-L174) limits DXMT to one of Vermut's Wine builds. Verify the selected engine exposes Metal views and loads the expected libraries. Keep sync settings consistent across the prefix and restart the client before testing a different backend.

## Before importing or shipping components

Vermut's [MIT license](https://github.com/Contessafry/Vermut/blob/3ad9649ee0ff88812052af3672992dfa354c1892/LICENSE) requires retaining its copyright and permission notice when copying substantial portions. Track imported files and revisions. Review runtime binaries, bundled libraries, artwork and store marks separately. Keep the proprietary Apple graphics layer and commercial game files out of the repository.

Vermut's [third-party inventory](https://github.com/Contessafry/Vermut/blob/3ad9649ee0ff88812052af3672992dfa354c1892/THIRD_PARTY.md) misidentifies the DXMT license boundary. The top-level license for [DXMT v0.80](https://github.com/3Shain/dxmt/blob/589adb780354b461645b29999cefaf533594ee99/LICENSE) is MIT. [DXMT v0.81](https://github.com/3Shain/dxmt/blob/ca4f7fb1865e8b5bf4e09026ed1763898b2e6709/LICENSE) specifies LGPL 2.1 or later. Before distributing any build, verify its precise revision, dependencies, notices and corresponding source availability.
