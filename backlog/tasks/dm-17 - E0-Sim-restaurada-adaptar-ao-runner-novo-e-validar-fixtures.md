---
id: DM-17
title: 'E0 Sim restaurada: adaptar ao runner novo e validar fixtures'
status: To Do
assignee: []
created_date: '2026-12-20T21:14:26Z'
labels:
  - sim
dependencies: []
priority: high
ordinal: 5000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
A sim antiga (imath rng grid astar movement world spawner mob_ai combat damage) foi restaurada da tag pre-reinicio-2026-12 com testes fixtures data e adapters. Adaptar os testes restaurados a convencao do runner atual (client-godot/tests/run_all.gd) sem alterar a logica da sim, salvo bugs comprovados por teste. Conforme specs/02-sim-base.md. Arquivos permitidos: client-godot/tests/test_*.gd, client-godot/tests/replay_runner.gd, client-godot/sim/*.gd (so correcao de bug comprovado), client-godot/adapters/local_server.gd. Fora de escopo: nova logica de jogo, view, hostilidade de PvP, facao.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 tools/test.sh roda todos os testes restaurados e imprime 0 falhou com exit code 0
- [ ] #2 Todas as fixtures de client-godot/fixtures/ passam no replay_runner
- [ ] #3 Alterar um evento esperado em uma fixture faz o teste falhar (verificado e revertido)
- [ ] #4 Nenhum float randi randf ou Time em client-godot/sim/
- [ ] #5 Nenhuma regra de uma entidade por tile em client-godot/sim/
- [ ] #6 Todo bug corrigido na sim tem um teste que o reproduz
<!-- AC:END -->
