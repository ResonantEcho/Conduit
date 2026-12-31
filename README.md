# Conduit

A native SwiftUI launcher for Windows games on Apple Silicon. Epic Games is the default storefront. Steam remains available in its own tab.

**0.3.0 development prototype.** Game compatibility is unverified. This repository contains original launcher code. It does not bundle Wine, DXMT, Steam, Rockstar software or games.

## Build on a Mac

Use Apple Silicon, macOS 14 or newer and a Swift 6 toolchain with the macOS SDK.

```sh
git clone https://github.com/ResonantEcho/Conduit.git
cd Conduit
bash package-dmg.sh
open .build/Conduit-0.3.0-arm64.dmg
```

The script runs unit tests, creates a disk image and checks the ad hoc signed app on the mounted image. Drag Conduit to Applications. It is neither notarized nor a production installer. The [macOS workflow](https://github.com/ResonantEcho/Conduit/actions/workflows/mac.yml) also packages the app on successful runs.

## Epic Games

1. Choose **Install Wine & Legendary** on first launch. Setup fetches missing components directly from upstream, checks SHA-256 before extraction, and stores them in ~/Library/Application Support/Conduit/Components. Already selected executables are preserved. Setup can be deferred and reopened from the banner. Internet access is required for first setup. Allow Rosetta if macOS requests it for the Intel Wine engine.
2. Click **Sign in**, complete Epic login in your browser and paste only the one-time authorizationCode value into the masked field. Never send codes to support. Conduit passes it to Legendary over standard input. Legendary stores its own session under ~/Library/Application Support/Conduit/Epic/Legendary. **Refresh** reuses that session. **Sign out** removes the local login and leaves games installed.
3. Search your Windows library and confirm an install or update. Downloads go to the Games directory under Conduit/Epic. The progress indicator shows activity only. Cancel requests interruption and can leave partial files. Refresh to check install state.
4. Use **Play** after installing a game. Each Epic ID gets a separate prefix. The selected Wine path is shared with the Steam tab. Account access, actual downloads, graphics, secondary launchers and gameplay still need real-world validation. A launch request does not establish compatibility.

The CLI integration follows [Legendary at 170964e](https://github.com/legendary-gl/legendary/blob/170964e75affc0c04be467ec2b12879376738ef5/legendary/cli.py). No Legendary code or runtime is bundled. The library is limited to titles with Windows assets available through Legendary. No cloud save synchronization, automatic graphics setup or Epic-specific GTA profile yet. Next test a small owned game, restart, refresh, launch and sign out before trying titles requiring publisher clients.

## Steam experiment

1. Use the Wine installation from setup or select a custom Wine executable. Check its architecture and Rosetta requirements. DXMT support depends on the specific Wine build. See [graphics checks](docs/DXMT.md).
2. Use **Get installer** to visit Steam. Choose the Windows download. Confirm its source before selecting SteamSetup.exe in **Install Steam**. The filename check does not authenticate the installer.
3. Keep the default Windows install location. Conduit sets WINEPREFIX to `~/Library/Application Support/Conduit/Bottles/steam`. A separate prefix isolates settings but does not sandbox Windows programs.
4. Refresh after installation. Use **Open Steam**, sign in through Steam and install **Grand Theft Auto V Legacy** (271590). Finish any required Rockstar account setup in the official client.
5. Select **Launch Story Mode**. This sends Steam an app launch request with [Rockstar's Story Mode argument](https://support.rockstargames.com/articles/1nenwhZlVrJY6CTFeSS2Fx/grand-theft-auto-online-battleye-faq). Check the actual game window. A successful process exit does not prove the game started. GTA Online is outside the scope of this profile.

## Engineering handoff

The app detects the default Windows Steam executable only. It does not check game installation, apply graphics settings, install dependencies or manage running sessions. Tests check command construction using temporary files and never launch Wine. No game credentials are requested by Conduit.

Next, verify a repeatable Steam sign-in with a pinned runtime, add Steam library and manifest detection, then test Rockstar sign-in, frame presentation and save reload on hardware. Record exact versions and failures without credentials or account identifiers. See [Vermut source review](docs/UPSTREAM.md) for integration options and licensing notes.

## Runtime sources and testing

* [Legendary 0.21.1](https://github.com/legendary-gl/legendary/releases/tag/0.21.1) macOS arm64, [GPL v3](https://github.com/legendary-gl/legendary/blob/0.21.1/LICENSE).
* [Grapple Wine 1.0.2 engine and corresponding source](https://github.com/MartijnBud/grapple-releases/releases/tag/v0.2.5-beta.1). Wine is LGPL 2.1 or later. Other engine files retain their own terms. Conduit fetches only the Wine archive, excluding the separate D3DMetal download.
* No binaries are mirrored in this repository or DMG. Each component is independently replaceable. Verify upstream release digests before changing Components.swift.
* Run the live download, reuse and version checks with `CONDUIT_VERIFY_RUNTIME=1 swift test`. CI enables them. Normal local tests skip network access.
