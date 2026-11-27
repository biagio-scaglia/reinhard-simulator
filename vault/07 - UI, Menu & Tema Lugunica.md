---
title: UI, Menu & Tema Lugunica
tags:
  - gamedev
  - ui
  - ux
  - godot
---

# UI, Menu & Tema Lugunica

Torna a [[00 - Home]]. Vedi anche [[03 - Architettura Godot]].

## Tema Visivo Unificato (`LugunicaTheme.gd`)

Invece di usare i pannelli grigi di default di Godot, `LugunicaTheme.get_theme()` genera in memoria un `Theme` condiviso:
- **Pannelli (`PanelContainer`)**: sfondo indaco notte (`#131525` al 92%) con bordo oro reale da `2 px` (`#d6ae56`) e angoli smussati (`6 px`).
- **Pulsanti (`Button`)**: stato `normal` indaco, `hover`/`focus` con bordo oro brillante, `pressed` cremisi reale.

---

## Flusso Schermate

```text
MainMenu.tscn (Start Arena / Options / Quit)
   │
   ├──► OptionsMenu.tscn (SFX Volume, Mute SFX, Music Volume, Mute Music,
   │                      Screen Shake, Damage Numbers, Auto-Respawn)
   │
   └──► Main.tscn (Arena + TopLeft Stats + TopRight Spawner + Bottom SkillBar)
           │
           └── [ESC] ──► PauseOverlay (Resume / Options / Main Menu)
```

- **Skill Bar**: i pulsanti in basso (`Attack [Space]`, `Skill 1 [1]`, `Skill 2 [2]`, `Skill 3 [3]`, `Ultimate [4]`, `Cast [C]`) sono cliccabili anche col mouse e si illuminano in tempo reale quando la mossa è attiva.
