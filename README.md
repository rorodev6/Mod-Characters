<div align="center">

# Mod Characters

### Mandy character appearance mods for VIctory

![Platform](https://img.shields.io/badge/platform-Windows-0078D4)
![Installer](https://img.shields.io/badge/installer-BAT%20%2B%20PowerShell-5391FE)
![Variants](https://img.shields.io/badge/variants-Normal%20%7C%20Bikini-db7093)
![Status](https://img.shields.io/badge/status-experimental-orange)

[Download the project](https://github.com/rorodev6/Mod-Characters/archive/refs/heads/main.zip) · [Releases](https://github.com/rorodev6/Mod-Characters/releases) · [Report an issue](https://github.com/rorodev6/Mod-Characters/issues)

</div>

Replace Lucia's appearance with Mandy using a Windows installer that checks archive compatibility, keeps original backups and supports switching between two outfits.

## Choose your look

| Variant | Outfit |
| --- | --- |
| **Mandy Normal** | Cropped top, denim shorts and sandals |
| **Mandy Bikini** | Bikini top, matching bottom and sandals |

The modifications cover face shape, selected skin references, hairstyle and wardrobe references. The bikini pieces were identified from the supplied `Mandy_Bikini.blend` reference and matched to native game resources.

## Install

1. Download and extract the complete project or release ZIP.
2. Close the game and VIctory.
3. Run **`Install-Mandy.bat`**.
4. Enter the game dump folder containing `packs.rpf`.
5. Choose **Mandy Normal** or **Mandy Bikini**.
6. Wait for the verification, backup and installation messages, then launch the game normally.

Keep `Install-Mandy.ps1`, `manifest.json` and the entire `payload` folder beside the BAT file. Python and Blender are unnecessary for installation. Windows PowerShell must allow local scripts to run.

Allow at least **13 GB of free space** on the game drive for backups and staged archives. Extra space may be needed after an interrupted attempt.

## Backups and restoration

The installer saves verified original archives in **`.MandyBackup`** inside the selected game folder. It builds and verifies replacement files before installing them.

Run the same BAT file again to switch variants. Choose **Restore original game files** to restore the backed-up archives. Keep `.MandyBackup` until you have finished using the mod.

If installation reports an error, keep the backup and any `.MandyStage-*` folder. The installer attempts to restore originals if replacing the staged archives fails.

## Compatibility

This package targets **one exact local dump version**. The manifest records SHA-256 checksums for the original archives and both variants. Unsupported versions and independently modified archives are rejected before installation.

| Archive | Original size |
| --- | ---: |
| `packs.rpf` | 4,798,213,264 bytes |
| `data/ttdb/peds/ttdb_peds_2_3.ttpf` | 937,699,072 bytes |

The payload contains the replacement blocks required by the installer. Your own compatible game files supply the rest of each archive.

## Current validation

- Modified compressed streams are decompressed and compared with their intended contents during preparation.
- DirectStorage traces confirm the selected hairstyle and bikini resources can be loaded.
- Body visibility masks from replaced clothing have been adjusted after testing revealed missing sections of the body.
- A regression affecting Jason's hairstyle was traced to shared references. Those shared asset and preset fields were restored and checked against the original data.

Visual verification across every cutscene, clothing state and gameplay animation is ongoing. The complete skin-tone and detail-layer transfer remains incomplete. Shared wardrobe resources may affect other characters, so this is an **experimental mod**.

When reporting an issue, include the variant, scene, a screenshot and whether you installed over original files or switched from another variant. Keep personal paths and unrelated logs out of public reports.

## Project layout

```text
Install-Mandy.bat    Windows menu entry point
Install-Mandy.ps1    Compatibility checks, backups, patching and restoration
manifest.json       Original and output hashes, patch boundaries
payload/            Binary patch blocks for both variants
AGENT.MD            Instructions for coding agents and maintainers
```

## Maintainer checks

Use an isolated copy of the two required archives when testing installation.

```powershell
.\Install-Mandy.ps1 -Game "D:\GameTest" -Mode normal -CheckOnly
.\Install-Mandy.ps1 -Game "D:\GameTest" -Mode normal
.\Install-Mandy.ps1 -Game "D:\GameTest" -Mode bikini
.\Install-Mandy.ps1 -Game "D:\GameTest" -Mode restore
```

After every payload change, regenerate the manifest, verify the output hashes, exercise installation and restoration, and test both Lucia and Jason in the affected scenes.
