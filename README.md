# Reinhard Simulator ⚔️

A non-commercial, fan-made **anti-stress 2D action sandbox for Android** built with **Godot 4** and **Spine 3.6.53** assets, featuring an accompanying **Obsidian Vault** for GameDev documentation.

> **Disclaimer:** Non-commercial fan project made for learning and fun.

## Features

- **Pure GDScript Spine 3.6.53 Runtime** (`Spine36Player.gd`): No custom C++ engine build required. Supports bone transforms, attachment swapping, Bézier/stepped curves, `additive` blending, timeline events and **root-motion extraction** (skills move Reinhard for real instead of snapping back).
- **Touch-first controls**: multitouch D-pad (◀ ▶, Jump, Dodge) and round skill orbs (Slash, Gale, Rend, Heaven, Cast, Sword Saint) — hold a direction and attack at the same time. Input buffering and cancel windows after the last hit of each move. Android back button pauses / closes menus; the game auto-pauses when it loses focus.
- **Intro cutscene**: letterbox, camera push-in, Reinhard's entrance in a pillar of light and the *Reinhard van Astrea — The Sword Saint* title card (tap to skip). Ultimate cut-in banner and combo-tier banners.
- **Combat juice**: critical hits, per-enemy damage rolls, light/heavy hit-stop (throttled on multi-hit skills, no strobing), big combo counter with tiers, persistent best combo, procedural sword arcs, spawn/death bursts.
- **Animated pixel-art enemies**: *Training Dummy*, *Mana Slime*, *Witch Cultist* and *Royal Knight*, 4×4 sheets (`Idle`, `Move`, `Hit`, `Death`) with 3-tone shading and coloured outlines; they keep their distance from each other instead of stacking.
- **Royal courtyard tileset**: brick variants, arched gothic windows, winged-sword banners, fluted marble pillars, gold-inlaid marble floor.
- **Orchestral procedural OST**: separate seamless loops for the menu (strings, harp, choir) and the battle (string ostinato, brass theme, taiko, choir), crossfaded between scenes.
- **Royal Lugunica UI**: Cinzel + Alegreya Sans fonts, slanted gold-trimmed buttons with hover/press animations, scene fade transitions, settings saved to `user://settings.cfg`.

## Project Structure

- `godot/` — Godot 4 project (`res://scenes/ui/MainMenu.tscn` as main scene)
- `tools/` — Python generators for the OST (`gen_ost.py`, needs numpy + scipy), enemy sheets (`gen_enemies.py`) and tileset (`gen_tiles.py`, Pillow)
- `vault/` — Obsidian Vault with architecture, art direction, and GameDev notes

## Credits

- Fonts: [Cinzel](https://github.com/google/fonts/tree/main/ofl/cinzel) and [Alegreya Sans](https://github.com/google/fonts/tree/main/ofl/alegreyasans), SIL Open Font License 1.1 (licence files in `godot/assets/fonts/`).
