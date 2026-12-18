---
id: DM-10
title: 'C5a Sim: stats, dano e ataque do jogador'
status: In Progress
assignee:
  - '@agent'
created_date: '2026-12-16T16:33:22Z'
updated_date: '2026-12-16T16:33:59Z'
labels:
  - client sim
dependencies: []
priority: high
ordinal: 3000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Implementar stats, formula de dano e comando attack do jogador conforme specs/33-combate-basico.md. Arquivos permitidos: client-godot/sim/damage.gd, client-godot/sim/combat.gd, client-godot/sim/world.gd, client-godot/tests/test_combat.gd, client-godot/fixtures/combat_player.json. Fora de escopo: ataque de mobs, morte do jogador, skills, view.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Dano usa a formula inteira e minimo 1 com testes em defesa 0 e defesa muito alta
- [ ] #2 attack persegue ate attack_range e ataca a cada intervalo convertido em ticks
- [ ] #3 Alvo inexistente morto ou o proprio jogador gera command_rejected com motivo
- [ ] #4 move_to cancela o ataque em curso
- [ ] #5 Morte de mob emite died com killer_id e respawn do 32 continua funcionando
- [ ] #6 Entidade morta por id menor no tick nao age depois (teste dedicado)
- [ ] #7 Fixture combat_player.json passa e falha se um evento esperado for alterado
- [ ] #8 Nenhum float em client-godot/sim/
<!-- AC:END -->
