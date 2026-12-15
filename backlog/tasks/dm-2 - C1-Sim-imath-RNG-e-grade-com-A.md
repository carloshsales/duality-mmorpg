---
id: DM-2
title: 'C1 Sim: imath, RNG e grade com A*'
status: To Do
assignee: []
created_date: '2026-12-15T09:34:50Z'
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
- [ ] #1 imath fornece divisao e modulo com piso e testes com numeros negativos
- [ ] #2 RNG mulberry32 com mesma semente gera mesma sequencia e sequencias de sementes diferentes divergem
- [ ] #3 Valores do RNG para semente 1 (primeiros 10) salvos em client-godot/fixtures/rng_seed1.json e conferidos por mim contra a implementacao de referencia em JS
- [ ] #4 A* devolve o caminho esperado num mapa fixo (golden)
- [ ] #5 Diagonal nao corta quina de parede
- [ ] #6 Dois caminhos de custo igual resolvem pelo desempate da spec (teste dedicado)
- [ ] #7 Sem caminho devolve array vazio e destino em parede tambem
- [ ] #8 Nenhum float nem randi/randf em client-godot/sim/
<!-- AC:END -->
