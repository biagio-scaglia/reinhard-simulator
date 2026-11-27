---
title: Assets & Animazioni Spine
tags:
  - assets
  - spine
  - animazioni
---

# Assets & Animazioni (Spine 3.6.53)

Torna a [[00 - Home]]. Vedi anche [[03 - Architettura Godot]].

Tutti gli sprite sono esportati con **Spine 3.6.53** (senza mesh deformate: usano region attachment, trasformazioni di ossa, cambio attachment frame-by-frame, blend `additive` ed eventi).

---

## 1. Scheletro Principale — `108437112`

- File: `108437112.json`, `108437112.atlas`, `108437112.png` (2048×1024)
- Ossa chiave:
  - `root` → `MAIN` (corpo del personaggio, `y: 80`), `HPBAR`, `DAMAGEAREA` (bounding box per hitbox), `EF` (effetti integrati: `ef_dash_main`, `ef_graund_wave`, `ef_graund_earth`, `ef_graund_stamp`, `ef_slash_A`, `ef_slash_line_A..D`, `ef_aura_dash`, `ef_jet_aura`).
- Slot con `blend: "additive"`: quasi tutti gli slot `ef_*` e `*_ef`.

### Animazioni disponibili (`12`)

| Nome | Durata approx | Tipo | Eventi principali |
| :--- | :--- | :--- | :--- |
| `idle` | 0.80s | Loop | — |
| `in` | 1.70s | Ingresso | `Event` (`summon_3`), `Sound1` |
| `in2` | 1.00s | Ingresso rapido | `Event` (`summon_3`), `Sound1` |
| `front` | statico/posa | Movimento | — |
| `back` | 0.67s | Schivata/teletrasporto | `Sound1` (`cri_se_battle_teleport`) |
| `cast` | 1.17s | Cast / Item | `Voice` (`cri_843_voice_item`) |
| `damage` | statico/posa | Hit reaction | — |
| `attack1` | 1.50s | Attacco base | `Hit`, `shakeGround`, `Sound1`, `Sound3`, `Voice` |
| `skill1` | 1.33s | Skill 1 | `Hit` (x2), `shakeGround` (x3), `Sound1`, `Sound2`, `Voice` |
| `skill2` | 1.33s | Skill 2 | `Hit` (x3), `shakeGround` (x3), `Sound1`, `Sound2`, `Voice` |
| `skill3` | 3.67s | Skill 3 | `Hit`, `shakeGround`, `Sound1..3`, `Voice` |
| `skill5` | — | Skill 5 (Ultimate) | Eventi di impatto e VFX dedicati |

---

## 2. Scheletro VFX — `10843ef`

- File: `10843ef.json`, `10843ef.atlas`, `10843ef.png` (2048×2048)
- Contiene i layer di effetti speciali sovrapposti al personaggio o al bersaglio.

### Animazioni disponibili (`11`)

- `empty` (stato vuoto/reset)
- `item`
- `1-ataack1`, `2-ataack1`
- `1-skill1`, `2-skill1`
- `1-skill2`, `2-skill2`
- `1-skill3`, `2-skill3`
- `2-skill5`

---

## 3. Idle Standalone — `108437112idle`

- File: `108437112idle.json`, `108437112idle.atlas`, `108437112idle.png` (256×256)
- Contiene solo l'animazione `idle` (4 frame: `idle_00`..`idle_03`), utile per icone UI, preview leggere o schermate di selezione.
