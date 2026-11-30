# Reinhard Simulator ⚔️

A non-commercial, fan-made **anti-stress 2D action sandbox for Android** built with **Godot 4** and **Spine 3.6.53** assets, featuring an accompanying **Obsidian Vault** for GameDev documentation.

> **Disclaimer:** Non-commercial fan project made for learning and fun.

## Features

- **Pure GDScript Spine 3.6.53 Runtime** (`Spine36Player.gd`): No custom C++ engine build required. Supports bone transforms, attachment swapping, Bézier/stepped curves, `additive` blending, and timeline events.
- **Responsive Movement & Combat**: Walk (`A`/`D` or Arrows), Jump (`W`/`Up`) with dynamic ground shadow, Backstep (`S`), Attack (`Space`/`J`), Skills (`1`–`4`), and Cast (`C`).
- **Animated 2× Pixel-Art Enemies**: *Training Dummy*, *Mana Slime*, and *Witch Cultist* with 4×4 spritesheets (`Idle`, `Move`, `Hit`, `Death`), HP trail bars, knockback, squash & stretch, and auto-respawn.
- **Procedural Audio & Heroic OST**: 17 contextual `.wav` sound effects mapped dynamically to Spine events + seamless 16-second looping `ost_lugunica.wav`.
- **Royal Lugunica UI**: Start Menu, Options Menu (SFX/Music volume, mute, screen shake, damage numbers, auto-respawn), Pause Overlay (`ESC`), and interactive Skill Bar.

## Project Structure

- `godot/` — Godot 4.3+ project (`res://scenes/ui/MainMenu.tscn` as main scene)
- `vault/` — Obsidian Vault with architecture, art direction, and GameDev notes
