---
id: DM-15
title: 'D2 Spike: mobs, presets de qualidade e overlay'
status: To Do
assignee: []
created_date: '2026-12-18T12:10:25Z'
labels:
  - view
dependencies: []
priority: high
ordinal: 3000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Adicionar N mobs configuraveis, presets Minimo e Alto e overlay de FPS tempo de frame e draw calls conforme specs/01-spike-visual.md. Arte provisoria: so formas basicas do Godot. Arquivos permitidos: client-godot/spike/mob_spawner.gd, quality_presets.gd, perf_overlay.gd, spike.tscn, spike.gd. Fora de escopo: IA dos mobs, combate, Blender.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 N de mobs selecionavel entre 50 100 e 300 por tecla
- [ ] #2 Preset Minimo desliga sombras e MSAA e preset Alto liga sombras
- [ ] #3 Overlay atualiza a cerca de 10 Hz
- [ ] #4 [MANUAL] Exportei o build e medi FPS no PC alvo nos dois presets com 50 100 e 300 mobs
- [ ] #5 [MANUAL] Resultados registrados em docs/spike-resultados.md
<!-- AC:END -->
