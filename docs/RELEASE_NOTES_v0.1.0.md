# FFVII Rebirth Corel LOD Fix v0.1.0

Initial public release.

## Included

- `profiles/high-vram`: profile tested on a 24 GB RTX 4090.
- `profiles/balanced`: safer starting profile for 8-12 GB GPUs.
- `profiles/steam-deck`: conservative Steam Deck/handheld profile.
- `install-windows.ps1`: Windows installer.
- `install-proton.sh`: Proton/Linux/Steam Deck installer.
- `config/Input.ini`: binds `P` to the Unreal console for verification.

## Required Dependency

Download FFVIIHook Rebirth 2.2h or newer from Nexus Mods:

```text
https://www.nexusmods.com/finalfantasy7rebirth/mods/4
```

FFVIIHook is not included in this release.

## Windows Quick Install

```powershell
powershell -ExecutionPolicy Bypass -File .\install-windows.ps1 -FFVIIHookZip "$env:USERPROFILE\Downloads\FFVIIHook Rebirth.zip"
```

## Proton/Linux Quick Install

```bash
chmod +x ./install-proton.sh
./install-proton.sh --hook-zip "$HOME/Downloads/FFVIIHook Rebirth.zip"
```

## Steam Deck Quick Install

```bash
chmod +x ./install-proton.sh
./install-proton.sh --profile steam-deck --hook-zip "$HOME/Downloads/FFVIIHook Rebirth.zip"
```

Set this launch option if the DLL override is not applied automatically:

```text
WINEDLLOVERRIDES="xinput1_3=n,b" %command%
```

## Verify

Press `P` in-game and query:

```text
r.MassiveEnvironment.SimpleInstanceLODScale
```

Expected values:

```text
high-vram: 4
balanced: 2.5
steam-deck: 1.5
```
