---
id: DM-7
title: C3b Adaptador e view com movimento livre
status: Done
assignee: []
created_date: '2026-12-15T22:15:01Z'
updated_date: '2026-12-16T00:05:30Z'
labels:
  - client view
dependencies: []
priority: medium
ordinal: 7000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Ajustar o adaptador e a view para posicoes em subunidades, interpolacao e clique em ponto livre. Arquivos permitidos: client-godot/adapters/local_server.gd, client-godot/view/main.gd, client-godot/view/entity_view.gd, client-godot/tests/test_local_server.gd. Fora de escopo: mudanca de perspectiva, arte, colisao entre entidades.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Latencia configuravel em ticks continua passando no teste headless
- [ ] #2 [MANUAL] Clique move o jogador em linha reta ate o ponto sem teleporte
- [ ] #3 [MANUAL] Movimento contorna parede com suavizacao e desliza ao tocar em quina
- [ ] #4 [MANUAL] Setas de direcao seguem as 8 direcoes sem tremor
- [ ] #5 [MANUAL] Latencia de 2 e 4 ticks continua jogavel
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Ajustado LocalServer/view/entity_view para posicoes em subunidades (x/y int) e interpolacao por tick; clique envia ponto livre em subunidades. Testes headless: bash tools/test.sh passou (confirmado pelo usuario).
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
DM-7: adaptador local e view passaram a usar posicoes em subunidades (1000/tile) e clique em ponto livre; entity_view interpola por tick e usa dir do evento. Verificacao: usuario confirmou que bash tools/test.sh passou (AC1). AC2-AC5 sao [MANUAL] e nao foram marcados pelo agente.
<!-- SECTION:FINAL_SUMMARY:END -->
