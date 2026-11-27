---
title: Game Design
tags:
  - design
  - gameplay
  - reinhard-simulator
---

# Game Design — Reinhard Simulator

Torna a [[00 - Home]].

## Visione

**Reinhard Simulator** è un sandbox / action-combat simulator in 2D basato sulle animazioni e gli effetti originali di Reinhard. L'obiettivo iniziale è avere un'arena interattiva fluida dove poter:

1. Controllare Reinhard in tempo reale (movimento, attacco base, skill 1/2/3/5, cast, entrata scenica).
2. Vedere sincronizzati **personaggio + VFX** (`108437112` + `10843ef`), con screen-shake e feedback sugli impatti.
3. Espandere gradualmente il simulatore verso un **combat dummy / boss rush / wave survival**.

---

## Kit di Mosse & Controlli (MVP)

| Azione | Tasto | Animazione Corpo | Animazione VFX | Note |
| :--- | :--- | :--- | :--- | :--- |
| **Idle** | (automatico) | `idle` | `empty` | Loop continuo |
| **Attacco Base** | `Spazio` / `J` | `attack1` | `1-ataack1` / `2-ataack1` | Colpo rapido con scatto in avanti |
| **Skill 1** | `1` | `skill1` | `1-skill1` / `2-skill1` | Raffica di fendenti |
| **Skill 2** | `2` | `skill2` | `1-skill2` / `2-skill2` | Balzo + colpo pesante ad area |
| **Skill 3** | `3` | `skill3` | `1-skill3` / `2-skill3` | Salto in alto + impatto multiplo al suolo |
| **Skill 5 (Ultimate)** | `4` / `5` | `skill5` | `2-skill5` | Tecnica finale |
| **Cast** | `C` | `cast` | `item` | Animazione di caricamento / oggetto |
| **Avanti / Indietro** | `A` / `D` | `front` / `back` | — | Spostamento / teletrasporto indietro |
| **Entrata Scenica** | `E` | `in` / `in2` | — | Ingresso in arena |
| **Danno Subito** | `X` | `damage` | — | Reazione al colpo |

---

## Feedback & Juice

- **Screen Shake**: collegato all'evento Spine `shakeGround` (con intensità proporzionale al `float` dell'evento, es. `0.4`, `0.5`, `0.7`).
- **Hitbox & Hitstop**: l'osso `DAMAGEAREA` viene attivato durante le finestre di attacco; l'evento `Hit` segnala il frame esatto di contatto.
- **Audio (futuro)**: gli eventi `Sound1`, `Sound2`, `Sound3` e `Voice` contengono già i nomi originali dei cue audio per collegarli facilmente a `AudioStreamPlayer`.
