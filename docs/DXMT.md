# DXMT evaluation

DXMT translates Direct3D 10 and 11 to Metal through Wine. Conduit has no bundled DXMT build. GTA V Legacy remains unverified.

## Evidence

* [Source overview](https://github.com/3Shain/dxmt/blob/f9bff574266e135291e00099de2268738b1f72ce/README.md) and [license](https://github.com/3Shain/dxmt/blob/f9bff574266e135291e00099de2268738b1f72ce/LICENSE) at the reviewed revision identify LGPL 2.1 or later. Review the exact release, corresponding source and notices before redistribution.
* The [runtime specification](https://github.com/3Shain/dxmt/wiki/Device-System-Runtime-Specifications/512ed1e77d936c234242d351f1b423002e5b29d6) lists Apple Silicon, macOS 14 or newer and Wine 8 or newer. Check that the Wine driver exports the [required APIs](https://github.com/3Shain/dxmt/blob/f9bff574266e135291e00099de2268738b1f72ce/src/winemetal/unix/winemetal_unix.c#L1671-L1755). A Wine version check alone cannot establish compatibility.
* The [installation guide](https://github.com/3Shain/dxmt/wiki/DXMT-Installation-Guide-for-Geeks/512ed1e77d936c234242d351f1b423002e5b29d6) distinguishes built-in and native DLL layouts. Match overrides to the selected build. Avoid patching a shared Wine installation.

## Hardware acceptance tests

1. Record macOS, chip, Wine and DXMT builds. Use a disposable prefix with a dedicated runtime. Verify that missing driver exports and mismatched architectures produce actionable failures.
2. Render and present a frame in a known D3D11 test program. Confirm the active DXMT backend in logs to exclude accidental WineD3D fallback.
3. Launch Windows Steam and the Rockstar launcher. Enter GTA V Legacy Story Mode, play for 15 minutes, save, quit and reload. Record graphical defects, crashes and frame times without account details.
4. Restore the previous runtime and repeat the frame test to validate rollback.
