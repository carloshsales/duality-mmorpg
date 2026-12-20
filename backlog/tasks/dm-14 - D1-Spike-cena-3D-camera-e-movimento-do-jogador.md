---
id: DM-14
title: 'D1 Spike: cena 3D, camera e movimento do jogador'
status: To Do
assignee: []
created_date: '2026-12-18T12:10:19Z'
labels:
  - view
dependencies: []
priority: high
ordinal: 2000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Cena de teste conforme specs/01-spike-visual.md: terreno, obstaculos, jogador com WASD relativo a camera, camera de terceira pessoa com rotacao e zoom. Arte provisoria: so formas basicas do Godot. Arquivos permitidos: client-godot/spike/spike.tscn, spike.gd, camera_rig.gd, player_view.gd, client-godot/tests/test_spike_load.gd. Fora de escopo: mobs, overlay, presets.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 A cena carrega em teste headless sem erro
- [ ] #2 [MANUAL] WASD move o jogador na direcao da camera
- [ ] #3 [MANUAL] Arrastar o mouse gira a camera e a roda aplica zoom com limites
- [ ] #4 [MANUAL] Camera nao atravessa o terreno
<!-- AC:END -->
