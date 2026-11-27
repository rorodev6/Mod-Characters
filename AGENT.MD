# Agent instructions

## Purpose

Maintain an English-language Windows installer for the Mandy Normal and Mandy Bikini character appearance variants in VIctory.

## Scope and files

- `Install-Mandy.bat` starts the installer menu.
- `Install-Mandy.ps1` validates archives and payloads, creates backups, stages replacements, installs them and restores originals.
- `manifest.json` defines supported source files, SHA-256 hashes, output hashes and patch boundaries.
- `payload/` contains the replacement blocks used by each variant.
- `README.md` describes installation, compatibility and current validation limits.

## Working rules

1. Keep the menu, installer messages, README and contributor-facing documentation in English.
2. Perform development and installation tests on disposable archive copies.
3. Validate every source archive and payload before creating replacement archives. Preserve original backups before installation.
4. Build every output archive completely and validate its SHA-256 checksum before replacing game files.
5. Keep paths inside the selected game folder or installer directory. Use literal paths for filesystem operations.
6. Support repeated installation, switching variants and restoring originals from the original backups.
7. Handle offsets and file lengths with 64-bit arithmetic. The supported main archive exceeds 4 GB.
8. Preserve recovery files when an installation fails. Report the error clearly.
9. Keep full game archives, executables, local saves, account information and personal runtime logs out of this repository.
10. Keep change reports precise about what was actually tested.

## Character isolation

Lucia and Jason share some wardrobe references and colour presets. A global replacement previously applied Mandy's hairstyle to Jason.

Compare both characters' references before preparing a patch. Preserve shared entries at their original decompressed positions unless the implementation deliberately isolates the affected character. Validate Jason as well as Lucia after hairstyle or palette changes.

## Verification

- Parse the PowerShell installer with the PowerShell parser.
- Run source and payload compatibility checks.
- Install Normal, switch to Bikini, reinstall a variant and restore originals on an isolated copy.
- Compare generated files against the manifest's output SHA-256 hashes.
- Exercise unsupported-archive rejection before file replacement.
- Keep data consistent if staging or installation fails.
- Launch the game and inspect the affected scenes. Loading a resource in a trace establishes a read, while a screenshot establishes visible rendering.
- Check the introductory scene and the refrigerator scene, including clothing, hair colour, body visibility and Jason's original hairstyle.

The complete skin-tone and detail-layer transfer is still being investigated. Preserve that limitation in the README until verified.
