# Conduit

A native SwiftUI launcher for Windows games on Apple Silicon. The first target is the Steam edition of Grand Theft Auto V Legacy, Story Mode only.

**0.1.0 development prototype.** Game compatibility is unverified. This repository contains original launcher code. It does not bundle Wine, DXMT, Steam, Rockstar software or games.

## Build on a Mac

Use Apple Silicon, macOS 14 or newer and a Swift 6 toolchain with the macOS SDK.

```sh
git clone https://github.com/ResonantEcho/Conduit.git
cd Conduit
bash package-dmg.sh
open .build/Conduit-0.1.0-arm64.dmg
```

The script runs unit tests, creates a disk image and checks the ad hoc signed app on the mounted image. Drag Conduit to Applications. It is neither notarized nor a production installer. The [macOS workflow](https://github.com/ResonantEcho/Conduit/actions/workflows/mac.yml) also packages the app on successful runs.

## First experiment

1. Select a trusted, independently installed macOS Wine executable. Check its architecture and Rosetta requirements. DXMT support depends on the specific Wine build. See [graphics checks](docs/DXMT.md).
2. Use **Get installer** to visit Steam. Choose the Windows download. Confirm its source before selecting SteamSetup.exe in **Install Steam**. The filename check does not authenticate the installer.
3. Keep the default Windows install location. Conduit sets WINEPREFIX to `~/Library/Application Support/Conduit/Bottles/steam`. A separate prefix isolates settings but does not sandbox Windows programs.
4. Refresh after installation. Use **Open Steam**, sign in through Steam and install **Grand Theft Auto V Legacy** (271590). Finish any required Rockstar account setup in the official client.
5. Select **Launch Story Mode**. This sends Steam an app launch request with [Rockstar's Story Mode argument](https://support.rockstargames.com/articles/1nenwhZlVrJY6CTFeSS2Fx/grand-theft-auto-online-battleye-faq). Check the actual game window. A successful process exit does not prove the game started. GTA Online is outside the scope of this profile.

## Engineering handoff

The app detects the default Windows Steam executable only. It does not check game installation, apply graphics settings, install dependencies or manage running sessions. Tests check command construction using temporary files and never launch Wine. No game credentials are requested by Conduit.

Next, verify a repeatable Steam sign-in with a pinned runtime, add Steam library and manifest detection, then test Rockstar sign-in, frame presentation and save reload on hardware. Record exact versions and failures without credentials or account identifiers. See [Vermut source review](docs/UPSTREAM.md) for integration options and licensing notes.
