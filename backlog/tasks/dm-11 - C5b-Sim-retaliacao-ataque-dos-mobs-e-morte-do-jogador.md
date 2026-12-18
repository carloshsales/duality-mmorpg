---
id: DM-11
title: 'C5b Sim: retaliacao, ataque dos mobs e morte do jogador'
status: In Progress
assignee:
  - opencode
created_date: '2026-12-16T16:33:29Z'
updated_date: '2026-12-16T17:05:01Z'
labels:
  - client sim
dependencies: []
priority: high
ordinal: 4000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Retaliacao de passivos, ataque dos agressivos e morte e respawn do jogador conforme specs/33-combate-basico.md. Arquivos permitidos: client-godot/sim/combat.gd, client-godot/sim/mob_ai.gd, client-godot/sim/world.gd, client-godot/tests/test_combat_mobs.gd, client-godot/fixtures/combat_mobs.json. Fora de escopo: skills, loot, view.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Passivo atacado entra em chase contra o atacante e respeita leash
- [ ] #2 Agressivo em attack_range ataca a cada intervalo e emite attacked e damaged
- [ ] #3 Morte do jogador emite player_died e ele volta ao spawn com hp cheio apos 3000 ms
- [ ] #4 Durante o respawn nao recebe nem causa dano e rejeita attack
- [ ] #5 Execucao dupla com mesma semente gera eventos identicos
- [ ] #6 Fixture combat_mobs.json passa e falha se um evento esperado for alterado
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Read scope/specs and inspect existing sim combat/AI/tests/fixtures. 2. Extend SimWorld combat resolution: passive retaliation chase with leash, aggressive mob attacks on interval, player death/respawn at 3000 ms and respawn guards. 3. Add focused deterministic tests in test_combat_mobs.gd plus combat_mobs.json fixture and mismatch test. 4. Run tools/test.sh and verify all acceptance criteria before finalization.
<!-- SECTION:PLAN:END -->
