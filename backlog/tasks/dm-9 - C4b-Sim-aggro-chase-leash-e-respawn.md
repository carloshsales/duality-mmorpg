---
id: DM-9
title: 'C4b Sim: aggro, chase, leash e respawn'
status: Done
assignee:
  - '@codex'
created_date: '2026-12-16T10:30:10Z'
updated_date: '2026-12-16T13:32:20Z'
labels:
  - client sim
dependencies:
  - DM-8
priority: high
ordinal: 2000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Maquina de estados dos mobs conforme specs/32-mobs-e-spawn.md. Arquivos permitidos: client-godot/sim/mob_ai.gd, client-godot/sim/world.gd, client-godot/tests/test_mob_ai.gd, client-godot/fixtures/aggro_leash.json. Fora de escopo: dano, combate, colisao entre entidades, view.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Agressivo entra em chase ao jogador cruzar aggro_range e a comparacao usa distancia ao quadrado
- [x] #2 Passivo permanece idle mesmo com o jogador perto
- [x] #3 Repath a cada 5 ticks e para em attack_range emitindo mob_in_range
- [x] #4 Ao passar de leash_range o mob entra em returning ignora aggro volta a home e fica idle
- [x] #5 debug_kill e respawn apos respawn_ms em ticks com novo sorteio deterministico
- [x] #6 Eventos mob_state emitidos em cada transicao
- [x] #7 Fixture aggro_leash.json passa e falha se um evento esperado for alterado
- [x] #8 Execucao dupla com mesma semente gera eventos identicos
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Read existing sim/world/spawner/movement/tests patterns and DM-9 acceptance criteria. 2. Add sim/mob_ai.gd with pure integer mob-state logic (idle/chase/returning, aggro dist^2, repath every 5 ticks, attack_range stop, leash->returning->home, respawn countdown and deterministic respawn selection hook). 3. Extend SimWorld to store mob runtime state (state, target, respawn timer, path, no-progress), add debug_kill command (test-mode only), step mobs in id order emitting mob_state/mob_in_range/mob_spawned transitions as needed, and keep RNG deterministic. 4. Add fixture aggro_leash.json and tests/test_mob_ai.gd covering aggro/passive/repath+in_range/leash return/respawn+determinism and fixture mismatch check. 5. Run targeted Godot test for test_mob_ai.gd and record any env blocker for full suite.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Implemented pure integer mob AI in sim/mob_ai.gd and SimWorld runtime: aggro via squared distance, chase with repath every 5 ticks, stop at attack_range emitting mob_in_range, leash/returning->home->idle, debug_kill only in debug mode, deterministic respawn via sim RNG. Added fixture aggro_leash.json and tests/test_mob_ai.gd. Verification: test_mob_ai.gd 9/9 pass; test_spawn.gd 7/7 pass; full suite reaches test_mob_ai.gd with all 9 passing then hits pre-existing parse error in tests/test_movement.gd (const M = SimMovement), which is out of scope.
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
DM-9: maquina de estados de mobs na sim com aggro por dist^2, chase com repath a cada 5 ticks e parada em attack_range via mob_in_range, leash returning->idle, debug_kill em modo teste e respawn deterministico; eventos mob_state em transicoes. Arquivos: sim/mob_ai.gd (novo), sim/world.gd, tests/test_mob_ai.gd, fixtures/aggro_leash.json. Validacao: test_mob_ai.gd 9/9, test_spawn.gd 7/7; suite completa bloqueada apenas pelo erro pre-existente em tests/test_movement.gd (const M = SimMovement), fora de escopo.
<!-- SECTION:FINAL_SUMMARY:END -->
