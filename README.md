# FFVII Rebirth Corel LOD Fix

Configuration profile for FINAL FANTASY VII REBIRTH that reduces open-world object, foliage, and terrain pop-in by pushing Rebirth's `MassiveEnvironment` LOD and streaming thresholds farther out.

This is not a UE4SS mod and does not implement true dithered mesh cross-fades. It uses FFVIIHook to make Rebirth honor `Engine.ini` console variables that the stock game normally ignores or overwrites.

## What It Changes

- Extends normal Unreal Engine view distance and mesh LOD distances.
- Extends Rebirth's `MassiveEnvironment` object, terrain, and simple-instance LOD distances.
- Raises texture and MassiveEnvironment streaming budgets.
- Adds a console key binding so you can verify cvars in-game.

The profile was tuned from Corel-region testing on Steam/Proton. It improves the most visible "whole clusters appear at one radius" pop-in, especially for open-world props and vegetation.

## Requirements

- FINAL FANTASY VII REBIRTH, Steam or Epic.
- FFVIIHook Rebirth 2.2h or newer.
- One of this mod's included profiles.

Download FFVIIHook from Nexus Mods:

```text
https://www.nexusmods.com/finalfantasy7rebirth/mods/4
```

FFVIIHook is not bundled in this repository or release archive. Download it separately from Nexus and pass the archive to the installer.

## Profiles

```text
profiles/high-vram    Recommended for high-end GPUs, tested on RTX 4090.
profiles/balanced     Safer starting point for 8-12 GB GPUs.
profiles/steam-deck   Conservative Steam Deck/handheld profile.
```

The installers default to `high-vram` on desktop and allow `--profile steam-deck` or `-Profile steam-deck` for handheld use.

## Windows Install

1. Download this mod's release zip from GitHub and extract it.
2. Download the latest FFVIIHook Rebirth archive from Nexus.
3. Open PowerShell in the extracted mod folder.
4. Run:

```powershell
powershell -ExecutionPolicy Bypass -File .\install-windows.ps1 -FFVIIHookZip "$env:USERPROFILE\Downloads\FFVIIHook Rebirth-4-2-2h-1780706083.zip"
```

If the installer cannot find your game, pass the game folder:

```powershell
powershell -ExecutionPolicy Bypass -File .\install-windows.ps1 `
  -GameDir "D:\SteamLibrary\steamapps\common\FINAL FANTASY VII REBIRTH" `
  -FFVIIHookZip "$env:USERPROFILE\Downloads\FFVIIHook Rebirth-4-2-2h-1780706083.zip"
```

To use a different profile:

```powershell
powershell -ExecutionPolicy Bypass -File .\install-windows.ps1 -Profile balanced -FFVIIHookZip "C:\Users\you\Downloads\FFVIIHook Rebirth.zip"
```

## Proton/Linux Install

1. Download this mod's release zip and extract it.
2. Download the latest FFVIIHook Rebirth archive from Nexus.
3. Run:

```bash
chmod +x ./install-proton.sh
./install-proton.sh --hook-zip "$HOME/Downloads/FFVIIHook Rebirth-4-2-2h-1780706083.zip"
```

If Steam is installed somewhere unusual:

```bash
./install-proton.sh \
  --steam-root "$HOME/snap/steam/common/.local/share/Steam" \
  --hook-zip "$HOME/Downloads/FFVIIHook Rebirth-4-2-2h-1780706083.zip"
```

If the Wine DLL override does not take effect, add this Steam launch option:

```text
WINEDLLOVERRIDES="xinput1_3=n,b" %command%
```

Do not use the old UE4SS `dwmapi` override for this mod.

## Steam Deck Install

1. Switch to Desktop Mode.
2. Download this mod's release zip and FFVIIHook Rebirth from Nexus.
3. Extract this mod.
4. Open Konsole in the extracted folder.
5. Run:

```bash
chmod +x ./install-proton.sh
./install-proton.sh --profile steam-deck --hook-zip "$HOME/Downloads/FFVIIHook Rebirth-4-2-2h-1780706083.zip"
```

6. In Steam, open the game's Properties and set this launch option:

```text
WINEDLLOVERRIDES="xinput1_3=n,b" %command%
```

7. Return to Gaming Mode and launch the game.

## Verify In-Game

The installer adds `P` as a console key. In-game, press `P` and query:

```text
r.MassiveEnvironment.SimpleInstanceLODScale
```

Expected value for `high-vram`:

```text
4
```

You can also query:

```text
r.Streaming.PoolSize
r.MassiveEnvironment.ViewLODScale
```

If the console does not open, FFVIIHook may not be loaded or the input binding may have been overwritten.

## Manual Install

Copy one profile's `Engine.ini` to:

```text
Documents\My Games\FINAL FANTASY VII REBIRTH\Saved\Config\WindowsNoEditor\Engine.ini
```

Copy `config/Input.ini` to the same folder if you want the `P` console key.

Extract FFVIIHook's `End/Binaries/Win64/xinput1_3.dll` into:

```text
FINAL FANTASY VII REBIRTH\End\Binaries\Win64\xinput1_3.dll
```

For Proton/Linux, set:

```text
WINEDLLOVERRIDES="xinput1_3=n,b" %command%
```

## Troubleshooting

- Looks unchanged: verify the console value for `r.MassiveEnvironment.SimpleInstanceLODScale`. If it does not match the profile, FFVIIHook is not loading.
- Game does not start: remove `End/Binaries/Win64/xinput1_3.dll` and clear the `xinput1_3` launch override.
- Terrain holes or black patches: switch from `high-vram` to `balanced`, or from `balanced` to `steam-deck`.
- Stutter after fast camera turns: lower `r.Streaming.Boost` and `r.Streaming.MaxNumTexturesToStreamPerFrame`.
- Steam Deck performance too low: use `steam-deck`, not `high-vram`.

## Credits

This mod depends on FFVIIHook Rebirth by emoose. The cvar shape is informed by community Rebirth LOD/clarity work, especially Optimized Clarity.

See [THIRD_PARTY.md](THIRD_PARTY.md).
