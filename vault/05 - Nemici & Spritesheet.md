---
title: Nemici & Spritesheet
tags:
  - gamedev
  - pixel-art
  - spritesheet
  - enemies
---

# Nemici & Spritesheet (Pixel Art 2×)

Torna a [[00 - Home]]. Vedi anche [[03 - Architettura Godot]].

## Standard Dimensionale e Coerenza

Reinhard (`108437112.atlas` → `idle_00`) misura **42×77 pixel logici**, renderizzati con `scaleX: 2, scaleY: 2` (**84×154 px** a schermo).
Tutti i nemici seguono la stessa densità pixel: disegnati a **1×** con contorni scuri `#181422` e scalati **2× Nearest-Neighbor**.

---

## Struttura degli Spritesheet (`4×4`)

Ogni file in `godot/assets/sprites/enemies/` è una griglia uniforme **4 colonne × 4 righe** (`hframes = 4, vframes = 4` su `Sprite2D`):

| Riga | Stato (`AnimState`) | FPS | Comportamento |
| :--- | :--- | :--- | :--- |
| **0** | `IDLE` | 7 | Loop continuo |
| **1** | `MOVE` | 7 | Loop durante avvicinamento/oscillazione |
| **2** | `HIT` | 14 | One-shot al colpo, poi torna a `IDLE` |
| **3** | `DEATH` | 14 | One-shot fino al frame 3 + fade-out |

---

## Catalogo Nemici (`EnemyBase.gd`)

| Nemico | File | Cella (2×) | HP | Velocità | Ruolo Anti-Stress |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Training Dummy** | `dummy_sheet.png` | `96×144` | 600 | 0 | Bersaglio fisso con knockback ridotto (25%) |
| **Mana Slime** | `slime_sheet.png` | `96×96` | 140 | 75 | Nemico leggero che saltella e vola via ai colpi pesanti |
| **Witch Cultist** | `cultist_sheet.png` | `96×144` | 220 | 58 | Nemico umanoide alto quanto Reinhard, ideale per combo |

> [!tip] Design Anti-Stress
> I nemici si avvicinano fino a `95 px` di distanza per facilitare le combo, ma **non infliggono mai danni** al giocatore. Con `Auto-Respawn Enemies` attivo in `Options`, dopo `1.2s` dalla sconfitta riappare un nuovo nemico ai lati dell'arena.
