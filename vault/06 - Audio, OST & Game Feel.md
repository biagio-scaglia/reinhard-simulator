---
title: Audio, OST & Game Feel
tags:
  - gamedev
  - audio
  - ost
  - game-feel
---

# Audio, OST & Game Feel

Torna a [[00 - Home]]. Vedi anche [[03 - Architettura Godot]].

## 1. Sistema SFX Dinamico (`ReinhardController.gd`)

Per evitare tagli quando più suoni si sovrappongono (es. `skill_shot` + `explosion` + `hit`), `ReinhardController` usa un **pool circolare di 6 `AudioStreamPlayer`** con leggera variazione di pitch (`0.95`–`1.05`) per evitare ripetizioni meccaniche.

### Mappatura Eventi Spine → WAV
- **`Sound1` / `Sound2`**: `sword_swish.wav`, `skill_swish.wav`, `skill_shot.wav`, `explosion.wav`, `skill_explosion.wav`, `darkness_explosion.wav`, `skill_dash.wav`, `teleport.wav`, `landing.wav`, `sheathe.wav`.
- **`Sound3: setHitSound(...)`**: aggiorna dinamicamente `_current_hit_sound` prima che scatti l'evento `Hit`, scegliendo tra `se_battle_hands_hit`, `se_battle_swordslash_heavy`, `se_battle_hard_hit`, `se_battle_explosion_short`.
- **Movimento**: `footstep.wav` (ogni `0.24s` di camminata), `jump.wav`, `landing.wav`.
- **Eventi speciali**: `cast_chime.wav` su `cast`, `summon.wav` su `in` / `in2`.

---

## 2. Colonna Sonora (`MusicManager.gd`)

- File: `godot/assets/audio/ost_lugunica.wav` (16 secondi, 120 BPM, progressione `Dm - Bb - F - C / Dm - Gm - Bb - A`).
- `MusicManager.ensure_playing(get_tree())` aggancia un `AudioStreamPlayer` (`BgmPlayer`) direttamente a `SceneTree.root` con `PROCESS_MODE_ALWAYS` e `AudioStreamWAV.LOOP_FORWARD`.
- Risultato: la musica **non si interrompe mai** passando dal `MainMenu` all'Arena o aprendo il menu di Pausa.

---

## 3. Pilastri del Game Feel

1. **Hitstop** (`Main.gd`): sui colpi `heavy` (`skill2`, `skill3`, `skill5`), `Engine.time_scale` scende a `0.08` per `35 ms` reali.
2. **Screen Shake**: attivato sia dagli eventi Spine `shakeGround` sia dai colpi pesanti a segno (disattivabile in `Options`).
3. **Feedback Visivo Impatto**: flash bianco (`Color(2.4, 1.9, 1.9)`), squash & stretch, `HitSparks` (`CPUParticles2D`), scia gialla sulla barra HP (`HPBarTrail`) e `DamageNumber` fluttuanti.
