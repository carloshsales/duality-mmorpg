---
id: DM-2
title: 'C1 Sim: imath, RNG e grade com A*'
status: Done
assignee:
  - codex
created_date: '2026-12-15T09:34:50Z'
updated_date: '2026-12-15T12:38:45Z'
labels:
  - client sim
dependencies: []
priority: high
ordinal: 2000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Implementar a base inteira e deterministica da sim conforme specs/30-cliente-mvp.md. Arquivos permitidos: client-godot/sim/imath.gd, rng.gd, grid.gd, astar.gd, client-godot/tests/test_c1.gd. Fora de escopo: world, entidades, view.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 imath fornece divisao e modulo com piso e testes com numeros negativos
- [x] #2 RNG mulberry32 com mesma semente gera mesma sequencia e sequencias de sementes diferentes divergem
- [x] #3 Valores do RNG para semente 1 (primeiros 10) salvos em client-godot/fixtures/rng_seed1.json e conferidos por mim contra a implementacao de referencia em JS
- [x] #4 A* devolve o caminho esperado num mapa fixo (golden)
- [x] #5 Diagonal nao corta quina de parede
- [x] #6 Dois caminhos de custo igual resolvem pelo desempate da spec (teste dedicado)
- [x] #7 Sem caminho devolve array vazio e destino em parede tambem
- [x] #8 Nenhum float nem randi/randf em client-godot/sim/
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Ler estrutura atual de client-godot e testes existentes.\n2. Implementar sim/imath.gd (div/mod piso, helpers inteiros) e sim/rng.gd (mulberry32 uint32) conforme spec.\n3. Implementar sim/grid.gd e sim/astar.gd com vizinhos 8-dir, custo 10/14, sem cortar quina, desempate por f,h,índice.\n4. Criar testes test_c1.gd cobrindo imath negativos, RNG determinismo/divergência, fixture seed1, A* golden/corner tie/blocked/no-path; gerar fixture rng_seed1.json e validar com tools/test.sh.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Implementado IMath (floor_div/floor_mod por piso, ms_to_ticks arredondando para cima), SimRng (mulberry32 uint32, mascara 32-bit, imul32 por 16-bit), SimGrid (bounds/block/ASCII) e SimAStar (8-dir N,NE,E,SE,S,SW,W,NW; custo 10/14; anti-quina; desempate f,h,indice). Gerada fixture rng_seed1.json (seed 1, 10 valores) conferida com referencia JS (Node) e validada por teste. Verificacao: bash tools/test.sh => 14 passou 0 falhou (inclui smoke). Grep em sim/ sem float/randi/randf/Vector2/Time/Input/Node/SceneTree e sem operadores / ou % no codigo.
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Implementada base inteira/deterministica da sim C1 (imath, rng mulberry32, grid, astar 8-dir) com testes C1 e fixture rng_seed1.json (seed 1). Validado com bash tools/test.sh (14 passou, 0 falhou) e conferencia manual da sequencia RNG contra referencia JS (Node). Sem alteracoes em specs/content/decisions; sem world/entidades/view.
<!-- SECTION:FINAL_SUMMARY:END -->
