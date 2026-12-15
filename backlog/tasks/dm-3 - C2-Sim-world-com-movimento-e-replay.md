---
id: DM-3
title: 'C2 Sim: world com movimento e replay'
status: To Do
assignee: []
created_date: '2026-12-15T09:35:00Z'
labels:
  - client sim
dependencies: []
priority: high
ordinal: 3000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
World avanca por step(), aplica comandos move_to e emite eventos. Arquivos permitidos: client-godot/sim/world.gd, client-godot/tests/test_world.gd, client-godot/tests/replay_runner.gd, client-godot/fixtures/move_basic.json. Fora de escopo: mobs, combate, adaptador, view.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Comando move_to gera eventos moved tick a tick ate o destino
- [ ] #2 Velocidade de movimento definida em ms por tile e convertida em ticks pelo helper
- [ ] #3 Uma entidade por tile: em conflito vence o menor id e a outra recebe evento move_blocked
- [ ] #4 Comando com tick invalido gera command_rejected com motivo
- [ ] #5 Mesma semente e mesmos comandos executados duas vezes geram eventos identicos
- [ ] #6 Fixture move_basic.json passa no replay_runner e falha se um evento esperado for alterado
- [ ] #7 Eventos sao Dictionaries JSON-compativeis com type e tick
<!-- AC:END -->
