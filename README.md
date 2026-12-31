# Conduit

A native SwiftUI launcher for Windows games on Apple Silicon. Epic Games is the default storefront. Steam remains available in its own tab.

**0.2.0 development prototype.** Game compatibility is unverified. This repository contains original launcher code. It does not bundle Wine, DXMT, Steam, Rockstar software or games.

## Build on a Mac

Use Apple Silicon, macOS 14 or newer and a Swift 6 toolchain with the macOS SDK.

```sh
git clone https://github.com/ResonantEcho/Conduit.git
cd Conduit
bash package-dmg.sh
open .build/Conduit-0.2.0-arm64.dmg
```

The script runs unit tests, creates a disk image and checks the ad hoc signed app on the mounted image. Drag Conduit to Applications. It is neither notarized nor a production installer. The [macOS workflow](https://github.com/ResonantEcho/Conduit/actions/workflows/mac.yml) also packages the app on successful runs.

## Epic Games

1. Install the standalone macOS **Legendary** executable from [upstream releases](https://github.com/legendary-gl/legendary/releases/latest). Select the executable in Conduit. Standard Homebrew and user-local paths are detected. A downloaded file must have execute permission. Only use a trusted copy.
2. Click **Sign in**, complete Epic login in your browser and paste only the one-time authorizationCode value into the masked field. Never send codes to support. Conduit passes it to Legendary over standard input. Legendary stores its own session under ~/Library/Application Support/Conduit/Epic/Legendary. **Refresh** reuses that session. **Sign out** removes the local login and leaves games installed.
3. Search your Windows library and confirm an install or update. Downloads go to the Games directory under Conduit/Epic. The progress indicator shows activity only. Cancel requests interruption and can leave partial files. Refresh to check install state.
4. Select a trusted Wine executable to enable **Play**. Each Epic ID gets a separate prefix. The selected Wine path is shared with the Steam tab. Account access, actual downloads, graphics, secondary launchers and gameplay still need real-world validation. A launch request does not establish compatibility.

The CLI integration follows [Legendary at 170964e](https://github.com/legendary-gl/legendary/blob/170964e75affc0c04be467ec2b12879376738ef5/legendary/cli.py). No Legendary code or runtime is bundled. The library is limited to titles with Windows assets available through Legendary. No cloud save synchronization, automatic graphics setup or Epic-specific GTA profile yet. Next test a small owned game, restart, refresh, launch and sign out before trying titles requiring publisher clients.

## Steam experiment

1. Select a trusted, independently installed macOS Wine executable. Check its architecture and Rosetta requirements. DXMT support depends on the specific Wine build. See [graphics checks](docs/DXMT.md).
2. Use **Get installer** to visit Steam. Choose the Windows download. Confirm its source before selecting SteamSetup.exe in **Install Steam**. The filename check does not authenticate the installer.
3. Keep the default Windows install location. Conduit sets WINEPREFIX to `~/Library/Application Support/Conduit/Bottles/steam`. A separate prefix isolates settings but does not sandbox Windows programs.
4. Refresh after installation. Use **Open Steam**, sign in through Steam and install **Grand Theft Auto V Legacy** (271590). Finish any required Rockstar account setup in the official client.
5. Select **Launch Story Mode**. This sends Steam an app launch request with [Rockstar's Story Mode argument](https://support.rockstargames.com/articles/1nenwhZlVrJY6CTFeSS2Fx/grand-theft-auto-online-battleye-faq). Check the actual game window. A successful process exit does not prove the game started. GTA Online is outside the scope of this profile.

## Engineering handoff

The app detects the default Windows Steam executable only. It does not check game installation, apply graphics settings, install dependencies or manage running sessions. Tests check command construction using temporary files and never launch Wine. No game credentials are requested by Conduit.

Next, verify a repeatable Steam sign-in with a pinned runtime, add Steam library and manifest detection, then test Rockstar sign-in, frame presentation and save reload on hardware. Record exact versions and failures without credentials or account identifiers. See [Vermut source review](docs/UPSTREAM.md) for integration options and licensing notes.
