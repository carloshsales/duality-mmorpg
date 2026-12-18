---
id: DM-8
title: 'C4a Sim: dados de mobs e spawn deterministico'
status: Done
assignee:
  - '@codex'
created_date: '2026-12-16T10:30:05Z'
updated_date: '2026-12-16T11:03:22Z'
labels:
  - client sim
dependencies: []
priority: high
ordinal: 1000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Carregar definicoes de mobs e grupos de spawn recebidos pelo World e gerar os mobs de forma deterministica. Conforme specs/32-mobs-e-spawn.md. Arquivos permitidos: client-godot/sim/spawner.gd, client-godot/sim/world.gd, client-godot/data/test_mobs.json, client-godot/tests/test_spawn.gd, client-godot/fixtures/spawn_field.json. Fora de escopo: comportamento, combate, view.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Spawn usa so o RNG da sim e mesma semente gera as mesmas posicoes em duas execucoes
- [x] #2 Mobs nascem dentro do raio do grupo e somente em tile livre
- [x] #3 Sem tile livre apos 20 tentativas emite spawn_failed
- [x] #4 Cada mob guarda home e emite mob_spawned com entity_id tipo x y
- [x] #5 Fixture spawn_field.json passa e falha se um evento esperado for alterado
- [x] #6 A sim nao le arquivos e nenhum float em client-godot/sim/
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Read existing sim/world/rng/movement/grid patterns and DM-8/DM-9 scope boundaries. 2. Add SimSpawner (pure, deterministic) that uses SimRng to pick spawn positions inside group radius on free tiles (max 20 tries) and emits spawn_failed/mob_spawned data. 3. Extend SimWorld with API to receive mob defs + spawn groups (Dictionary), spawn on setup, store mobs with home, and emit mob_spawned events; keep no file I/O and int-only. 4. Create data/test_mobs.json and fixture spawn_field.json matching spec. 5. Add tests/test_spawn.gd covering determinism, radius/tile-free constraints, 20-try failure, home/entity fields, fixture pass/fail-on-change, and no-float scan for sim/. 6. Run tools/test.sh and record results.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Implemented deterministic mob spawn: SimSpawner uses only SimRng (next_range) to pick tile inside group radius (square sample + dist^2 check), rejects blocked/out-of-bounds/occupied tiles, max 20 attempts then emits spawn_failed. SimWorld.setup_mobs(data, seed) seeds RNG, sorts spawn groups by id, spawns in order, stores mobs with home/type/state fields, returns mob_spawned/spawn_failed events. No file I/O in sim; world preloads spawner script as code dependency. Added data/test_mobs.json, fixture spawn_field.json, tests/test_spawn.gd (7 tests). Verified: spawn-only test run passed (7/7). Full run_all.gd is blocked by pre-existing parse error in tests/test_movement.gd (const M = SimMovement) under Godot 4.8 in this env; local_server/c1 tests that executed before that failure passed.
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
DM-8: spawn deterministico de mobs. SimSpawner sorteia posicoes com SimRng (next_range), valida raio/dist2, tile livre/nao ocupado, max 20 tentativas -> spawn_failed. SimWorld.setup_mobs(seed,data) ordena grupos por id, spawna e guarda mobs com home/x/y/tipo/estado. Fixture spawn_field.json + test_spawn.gd (7 testes) passam no Godot 4.8 headless. Suite completa (run_all.gd) bloqueada por erro pre-existente em tests/test_movement.gd (const M = SimMovement).
<!-- SECTION:FINAL_SUMMARY:END -->
