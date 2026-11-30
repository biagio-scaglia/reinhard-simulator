# Changelog

## v0.5.0 — Sword Saint Update (Android)
- Fixed: skills no longer snap Reinhard back to his start position (root motion baked into the node)
- Fixed: ESC / back button now resumes from pause; OST now starts in the main menu
- Fixed: auto-respawn no longer ticks while paused or after "Clear"; focused HUD buttons no longer fire on Space
- Fixed: every enemy rolls its own damage; normal damage numbers show the real value
- Added intro cutscene, ultimate cut-in, combo banners, big combo counter, critical hits, input buffering
- Added multitouch pad, Android back-button handling, auto-pause on focus loss, landscape lock
- Redrew all enemy sheets and the courtyard tileset; new orchestral menu + battle OST with crossfade
- New logo/app icon, Cinzel + Alegreya Sans fonts, round skill orbs, button animations, scene fades, saved settings

## v0.4.0 — Audio & OST
- Added seamless looping heroic background OST (`ost_lugunica.wav`) with `MusicManager`
- Added Music Volume and Mute Background Music controls in `OptionsMenu`

## v0.3.0 — Visual & Gameplay Overhaul
- Redesigned all 3 enemy sprites as 4×4 animated 2× pixel-art spritesheets
- Added `LugunicaTheme` (midnight indigo + gold trim), Start Menu, Options, and Pause Menu
- Added hitstop, HP damage trail, hit sparks, floating damage numbers, and interactive Skill Bar

## v0.2.0 — Movement, SFX & Arena Tileset
- Added horizontal walking, jumping with gravity/shadow scaling, and backstep
- Generated 2× pixel-art Royal Lugunica arena tileset and procedural WAV sound effects

## v0.1.0 — Initial Setup
- Created Obsidian Vault (`vault/`) and Godot 4 project (`godot/`)
- Implemented pure GDScript `Spine36Player.gd` for Spine 3.6.53 skeletons
