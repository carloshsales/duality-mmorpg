---
id: DM-4
title: C3 Adaptador local e view de movimento
status: To Do
assignee: []
created_date: '2026-12-15T09:35:13Z'
labels:
  - client view
dependencies: []
priority: medium
ordinal: 4000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
LocalServer com send_command e sinal events, e view minima de clique para mover. Arquivos permitidos: client-godot/adapters/local_server.gd, client-godot/view/main.tscn, client-godot/view/main.gd, client-godot/view/entity_view.gd, client-godot/tests/test_local_server.gd. Fora de escopo: mobs, combate, arte final, persistencia.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 LocalServer expoe send_command(cmd) e emite events(batch) sem a view acessar a sim diretamente
- [ ] #2 Latencia configuravel em ticks aplicada a comandos e eventos, padrao 0, com teste headless que prova o atraso
- [ ] #3 A view so desenha eventos e envia comandos
- [ ] #4 [MANUAL] Clicar no chao move o jogador por A*, sem teleporte e com visual interpolado
- [ ] #5 [MANUAL] Setas de direcao em 8 direcoes e forma colorida por papel
- [ ] #6 [MANUAL] Latencia de 2 ticks e 4 ticks continua jogavel
<!-- AC:END -->
