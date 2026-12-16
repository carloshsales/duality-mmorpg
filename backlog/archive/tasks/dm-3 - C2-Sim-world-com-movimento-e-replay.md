---
id: DM-3
title: 'C2 Sim: world com movimento e replay'
status: In Progress
assignee:
  - '@opencode'
created_date: '2026-12-15T09:35:00Z'
updated_date: '2026-12-15T13:29:54Z'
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

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Implementado world.gd (step deterministico, move_to, cooldown por ms->ticks, conflito por menor id com move_blocked, rejeicao de tick invalido), replay_runner.gd (carrega fixture JSON, compara eventos, valida shape JSON), fixture move_basic.json e test_world.gd cobrindo ACs. Nao executei tools/test.sh com sucesso: GODOT_BIN nao definido neste ambiente (bash tools/test.sh retornou erro esperado de ambiente).
<!-- SECTION:NOTES:END -->
