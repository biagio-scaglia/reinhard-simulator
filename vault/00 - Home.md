---
title: Reinhard Simulator - Home
tags:
  - moc
  - reinhard-simulator
  - godot
  - gamedev
status: playable
---

# Reinhard Simulator ⚔️

> [!info] Progetto non commerciale
> Questo è un progetto **fan-made / personale** senza alcuno scopo di lucro, realizzato con **Godot 4** per divertimento, studio GameDev e sperimentazione anti-stress.

Benvenuto nel Vault di **Reinhard Simulator**! Qui è documentata tutta l'architettura, la pipeline pixel-art, il sistema audio/OST, i nemici animati e il game feel.

---

## Indice del Vault

### Design & Asset
- [[01 - Game Design]] — Concept anti-stress, controlli, loop di gioco
- [[02 - Assets & Animazioni]] — Inventario degli scheletri Spine 3.6.53 (`108437112`, `10843ef`, `108437112idle`) ed eventi
- [[05 - Nemici & Spritesheet]] — Pipeline pixel art 2×, spritesheet 4×4, state machine `Idle`/`Move`/`Hit`/`Death`

### Ingegneria Godot 4
- [[03 - Architettura Godot]] — Struttura modulare di `godot/`, `Spine36Player`, `ReinhardController` e `ArenaTiles`
- [[06 - Audio, OST & Game Feel]] — Sintesi WAV procedurale, `Sound3: setHitSound`, `MusicManager`, Hitstop, Screen Shake e Damage Numbers
- [[07 - UI, Menu & Tema Lugunica]] — `LugunicaTheme`, `GameSettings` statico, `MainMenu`, `OptionsMenu`, `PauseOverlay` e Skill Bar

### Produzione
- [[04 - Roadmap & Task]] — Stato avanzamento e idee future

---

## Stato Attuale

| Area | Stato | Dettagli |
| :--- | :--- | :--- |
| **Start Menu, Options & Pausa** | ✅ Pronto | Tutto in inglese, tema *Royal Lugunica* |
| **Player Spine 3.6 (GDScript)** | ✅ Pronto | `Spine36Player.gd` con `TEXTURE_FILTER_NEAREST` |
| **Movimento & Salto** | ✅ Pronto | Camminata `A/D`, salto `W` con gravità e ombra dinamica, `S` backstep |
| **3 Nemici Animati (4×4)** | ✅ Pronto | *Training Dummy*, *Mana Slime*, *Witch Cultist* + Auto-Respawn |
| **Audio SFX + OST Loop** | ✅ Pronto | 17 SFX contestuali + `ost_lugunica.wav` persistente tra scene |
| **Game Feel** | ✅ Pronto | Hitstop, Screen Shake, HP Trail, Hit Sparks, Damage Numbers |
