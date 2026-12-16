---
id: DM-4
title: C3 Adaptador local e view de movimento
status: Done
assignee:
  - '@opencode'
created_date: '2026-12-15T09:35:13Z'
updated_date: '2026-12-15T14:05:03Z'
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
- [x] #1 LocalServer expoe send_command(cmd) e emite events(batch) sem a view acessar a sim diretamente
- [x] #2 Latencia configuravel em ticks aplicada a comandos e eventos, padrao 0, com teste headless que prova o atraso
- [x] #3 A view so desenha eventos e envia comandos
- [ ] #4 [MANUAL] Clicar no chao move o jogador por A*, sem teleporte e com visual interpolado
- [ ] #5 [MANUAL] Setas de direcao em 8 direcoes e forma colorida por papel
- [ ] #6 [MANUAL] Latencia de 2 ticks e 4 ticks continua jogavel
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Criar LocalServer (RefCounted) embrulhando SimWorld com send_command, signal events(batch), configuracao de mapa/entidades e latencias separadas para comando e evento (set_latency_ticks aplica a ambas, padrao 0). 2. Fazer o adaptador carimbar o tick do comando com a latencia e enfileirar eventos da sim ate o tick de entrega; emitir snapshot de mapa/entidades pela mesma signal. 3. Criar main.tscn/main.gd: ciclo de tick fixo via adaptador, clique -> send_command, eventos -> views, desenho minimo da grade. 4. Criar entity_view.gd com seta em 8 direcoes, cor por papel e interpolacao tile a tile. 5. Escrever test_local_server.gd cobrindo API, JSON, latencia de comando, latencia de evento e latencia combinada. 6. Rodar bash tools/test.sh com GODOT_BIN apontando para Godot 4.8 e ajustar ate passar.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Implementado LocalServer com signal events(batch), comandos carimbados com tick + command_latency_ticks e fila de eventos com deliver_tick = tick_sim + event_latency_ticks; set_latency_ticks aplica ambas, padrao 0. Snapshot map_ready/entity_spawned sai pela mesma signal. View usa preload do adaptador, converte clique em move_to e entity_view interpola setas em 8 direcoes com cor por papel. Testes headless cobrem latencia de comando, de evento e combinada.

Validacao: bash tools/test.sh com GODOT_BIN=/mnt/c/Godot/Godot_v4.8-stable_win64.exe (WSL) => 26 passou, 2 falhou. Os 6 testes DM-4 passaram. As 2 falhas sao pre-existentes em test_world.gd (fora de escopo): test_speed_ms_converted_by_helper espera cooldown de 2 ticks e recebe 1; test_replay_fixture_move_basic reporta ticks_per_second divergente. Foi necessario registrar class_name no cache do Godot via --headless --editor --quit para SimWorld/LocalServer/EntityView serem visiveis no runner headless.
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Adicionado LocalServer (adapters/local_server.gd) com send_command, signal events(batch), latencia separada/ combinada em ticks e snapshot de mapa/entidades pela mesma signal. Criada view minima (view/main.tscn, main.gd, entity_view.gd): clique envia move_to, eventos alimentam grade e setas interpoladas em 8 direcoes com cor por papel; a view nao referencia a sim. Testes headless em tests/test_local_server.gd cobrem API, JSON e atrasos de comando/evento (padrao 0, 2 ticks e combinado). Verificacao: 6 testes DM-4 passaram; suite completa ficou 26/28 com duas falhas pre-existentes de DM-3 fora de escopo. Critérios MANUAL #4-#6 ficam para o dono; project.godot nao foi alterado (fora de escopo), abra res://view/main.tscn para testar.
<!-- SECTION:FINAL_SUMMARY:END -->
