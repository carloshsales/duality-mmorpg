---
id: DM-12
title: 'C-V0 Spike de visual: oblíqua x isométrica x 3D com formas do Godot'
status: To Do
assignee: []
created_date: '2026-12-16T16:35:30Z'
labels:
  - client view
dependencies: []
priority: high
ordinal: 5000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Cena de teste que desenha as mesmas entidades do LocalServer em tres modos alternados por tecla: 1 oblíqua 2D (eixos alinhados, achatada em Y), 2 isométrica 2D em losango 2:1, 3 3D com Camera3D ortogonal em angulo fixo e formas basicas (BoxMesh, CapsuleMesh, CylinderMesh). Sim e adaptador nao mudam. A projecao fica em view/projection.gd e a inversa converte o clique em subunidades. Arquivos permitidos: client-godot/view/projection.gd, client-godot/view/spike_visual.tscn, client-godot/view/spike_visual.gd, client-godot/view/entity_view_3d.gd, client-godot/tests/test_projection.gd. Fora de escopo: Blender, arte, combate, mudanca na sim, otimizacao. Arte provisoria: so formas basicas do Godot, sem Blender (task sem o rotulo blender).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Tecla 1 2 e 3 alterna os modos sem reiniciar e sem alterar o estado da sim
- [ ] #2 Projecao e inversa dos dois modos 2D voltam ao ponto original com erro de no maximo 2 subunidades (teste headless)
- [ ] #3 No modo 3D o clique vira ponto no plano y igual a 0 e e convertido em subunidades
- [ ] #4 A sim e o adaptador nao foram alterados (git diff mostra so os arquivos permitidos)
- [ ] #5 [MANUAL] Clique move o jogador nos tres modos com o mesmo comportamento
- [ ] #6 [MANUAL] Ordem de desenho correta: entidade mais ao sul aparece na frente nos tres modos
- [ ] #7 [MANUAL] Setas de 8 direcoes legiveis nos tres modos
- [ ] #8 [MANUAL] Comparei os tres modos e registrei minha escolha em docs/decisions.md
<!-- AC:END -->
