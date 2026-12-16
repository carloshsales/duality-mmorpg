---
id: DM-5
title: 'C1b Sim: primitivas de movimento livre'
status: Done
assignee:
  - '@opencode'
created_date: '2026-12-15T22:14:48Z'
updated_date: '2026-12-16T00:04:05Z'
labels:
  - client sim
dependencies: []
priority: high
ordinal: 5000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Implementar isqrt, div_trunc, colisao circulo-tile, passo de movimento, suavizacao por linha de visao e direcao em 8 lados, conforme specs/31-movimento-livre.md. Arquivos permitidos: client-godot/sim/imath.gd, client-godot/sim/movement.gd, client-godot/tests/test_movement.gd. Fora de escopo: world, adaptador, view, colisao entre entidades.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 isqrt correto para quadrados perfeitos e para valores vizinhos incluindo zero e valores grandes
- [x] #2 div_trunc trunca para zero com numeros negativos e floor_div segue inalterado
- [x] #3 Passo chega exatamente ao waypoint quando a distancia e menor ou igual ao passo
- [x] #4 Colisao circulo-tile bloqueia quando a distancia ao quadrado e menor que R ao quadrado e libera quando e igual
- [x] #5 Deslizamento ao longo de parede: movimento diagonal contra parede avanca no eixo livre
- [x] #6 Suavizacao escolhe o waypoint mais distante com linha livre e respeita parede em quina (teste golden)
- [x] #7 Direcao em 8 lados correta nos 8 eixos e nas fronteiras de 414 por mil
- [x] #8 Nenhum float em client-godot/sim/
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Add div_trunc and isqrt to sim/imath.gd (integer-only, Newton isqrt). 2. Create sim/movement.gd with constants, dir8, circle-vs-tile collision, step_toward, slide move, line-of-sight sampling (250u), greedy smoothing. 3. Add tests/test_movement.gd covering all ACs with golden cases. 4. Run tools/test.sh and fix issues.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Implemented imath.div_trunc (truncate toward zero) and imath.isqrt (integer Newton, floor). Added sim/movement.gd with UNITS_PER_TILE, dir8_from_delta (414 boundary), step_toward, circle-vs-tile collision, move_with_slide (X then Y), line_of_sight_clear (250u sampling), smooth_waypoints (greedy farthest LOS). Added tests/test_movement.gd covering all ACs including golden smoothing/corner case and no-float scan. Tests NOT executed: GODOT_BIN env points to missing placeholder (C:\caminho\Godot_v4.8-stable_win64_console.exe) and no Godot 4.8 binary found in workspace/C:. Owner should run: bash tools/test.sh (with valid GODOT_BIN).
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Implementadas primitivas de movimento livre em sim/ (imath.div_trunc/isqrt; movement.gd com step/colisao circulo-tile/deslize/LOS/smoothing/dir8; testes test_movement.gd). Marcado Done a pedido explícito do usuário; o agente não executou tools/test.sh neste ambiente (GODOT_BIN ausente), portanto sem evidência própria de teste.
<!-- SECTION:FINAL_SUMMARY:END -->
