---
id: DM-16
title: 'E0 Sim base: adaptar sim restaurada ao runner novo'
status: To Do
assignee: []
created_date: '2026-12-20T21:03:19Z'
labels:
  - sim
dependencies: []
priority: high
ordinal: 4000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Revisar e adaptar os arquivos restaurados da tag em client-godot/sim/ ao runner atual conforme specs/02-sim-base.md. Os testes antigos sao re-escritos para o formato do runner novo (test_*.gd em client-godot/tests/). Remover qualquer referencia a regra de uma entidade por tile. Arquivos permitidos: client-godot/sim/*.gd, client-godot/tests/test_sim_*.gd, client-godot/fixtures/rng_seed1.json. Fora de escopo: world, combate, adaptador, view.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 tools/test.sh roda os testes da sim e imprime 0 falhas com exit code 0
- [ ] #2 Valores do RNG para semente 1 batem com client-godot/fixtures/rng_seed1.json
- [ ] #3 imath tem floor_div div_trunc e isqrt com testes de numeros negativos e de valores grandes
- [ ] #4 Nenhum float randi randf ou Time em client-godot/sim/
- [ ] #5 Nenhuma regra de uma entidade por tile permanece
<!-- AC:END -->
