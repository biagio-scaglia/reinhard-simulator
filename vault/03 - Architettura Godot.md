---
title: Architettura Godot 4
tags:
  - godot
  - architettura
  - gdscript
  - gamedev
---

# Architettura Godot 4

Torna a [[00 - Home]]. Vedi anche [[05 - Nemici & Spritesheet]], [[06 - Audio, OST & Game Feel]], [[07 - UI, Menu & Tema Lugunica]].

## Struttura Modulare (`godot/`)

```text
godot/
├── project.godot
├── assets/
│   ├── audio/                 # 17 SFX .wav + ost_lugunica.wav
│   ├── spine/                 # 108437112, 10843ef, 108437112idle (.json/.atlas/.png)
│   ├── sprites/enemies/       # dummy_sheet.png, slime_sheet.png, cultist_sheet.png (4x4)
│   └── tiles/                 # arena_tileset.png (6x2, 64x64 pixel-art 2x)
├── scenes/
│   ├── Main.tscn              # Arena principale + HUD + PauseOverlay + OptionsMenu
│   ├── Reinhard.tscn          # Prefab Reinhard (Shadow + Body + VFX)
│   ├── enemies/EnemyBase.tscn # Prefab nemico modulare
│   └── ui/
│       ├── MainMenu.tscn      # Scena iniziale (Start Arena / Options / Quit)
│       ├── OptionsMenu.tscn   # Pannello opzioni riutilizzabile
│       └── DamageNumber.tscn  # Popup numeri di danno fluttuanti
└── scripts/
    ├── autoload/
    │   ├── GameSettings.gd    # class_name GameSettings (store statico senza reload autoload)
    │   └── MusicManager.gd    # class_name MusicManager (BgmPlayer persistente su root)
    ├── spine/
    │   └── Spine36Player.gd   # Runtime Spine 3.6.53 in puro GDScript
    ├── enemies/
    │   └── EnemyBase.gd       # State machine 4x4, HP trail, knockback, squash & stretch
    ├── ui/
    │   ├── LugunicaTheme.gd   # Generatore Theme programmatico (indaco + oro)
    │   ├── MainMenu.gd
    │   ├── OptionsMenu.gd
    │   └── DamageNumber.gd
    ├── ArenaTiles.gd          # TileSet + TileMapLayer + luci torce additive
    ├── ReinhardController.gd  # Movimento, salto, VFX sync, pool AudioStreamPlayer
    └── Main.gd                # Loop arena, hitstop, combo, spawn/respawn, pausa
```

---

## Lezioni GameDev Apprese nel Progetto

1. **Spine 3.6 in Godot 4 senza C++**:
   - Quando uno scheletro non usa mesh deformate (`type: "mesh"`), è possibile scrivere un player leggero in GDScript (`Spine36Player.gd`) che mappa direttamente ossa, region attachment (gestendo `rotate: true` di libGDX a +90°), curve Bézier, blend `additive` ed eventi timeline.
2. **Densità Pixel Coerente (`2× Nearest`)**:
   - Gli sprite di Reinhard hanno `scaleX: 2, scaleY: 2` su frame `42×77` (84×154 px a schermo). Impostare `TEXTURE_FILTER_NEAREST` su `Spine36Player`, `ArenaTiles` e `EnemyBase` evita sfocature e mantiene tutti i pixel allineati.
3. **`class_name` + `static` vs `[autoload]`**:
   - Usare `class_name GameSettings` con variabili `static` elimina errori di scope se l'editor è già aperto durante modifiche esterne a `project.godot`.
4. **Hitstop sicuro con `Engine.time_scale`**:
   - Quando si rallenta `Engine.time_scale = 0.08` per il hitstop, il timer di recupero deve usare `delta / maxf(Engine.time_scale, 0.01)` e va sempre resettato a `1.0` su pausa (`ESC`) o cambio scena.
