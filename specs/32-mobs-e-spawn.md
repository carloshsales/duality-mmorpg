# 32 — Mobs e spawn (sim)

Unidades, inteiros, RNG e fixtures: como em 30 e 31.

## Dados
- A sim não lê arquivos. O adaptador carrega o JSON e passa o Dictionary ao World.
- mob: id_tipo, nome, nivel, hp, velocidade (milésimos de tile/s), raio, comportamento ("passivo" | "agressivo"), aggro_range, leash_range, attack_range (subunidades), respawn_ms.
- grupo de spawn (no mapa): id_tipo, centro x,y, raio, quantidade, respawn_ms.

## Spawn
- Posição inicial sorteada pelo RNG da sim dentro do raio do grupo, só em tile livre. Até 20 tentativas, depois o mob não nasce e emite spawn_failed.
- Cada mob guarda home (ponto de nascimento).
- Evento mob_spawned {entity_id, tipo, x, y}.

## Comportamento (a cada tick, por ordem de id)
- passivo: parado em home. Sem alvo até existir dano (C5).
- agressivo: idle -> chase quando o jogador entra em aggro_range (distância ao quadrado). chase: repath a cada 5 ticks, usando o movimento livre. Para ao chegar em attack_range (evento mob_in_range, sem dano).
- leash: se o mob passar de leash_range de home, ou perder o alvo, vai para returning, volta para home, e fica idle. Durante o returning ignora aggro.
- Evento mob_state {entity_id, state} em cada transição.

## Respawn
- Mob morto reaparece após respawn_ms (convertido em ticks) no mesmo grupo, com novo sorteio.
- Até o C5 não há morte: só comando de teste debug_kill {entity_id}, aceito apenas em modo de teste.

## Fora de escopo
Dano, combate, loot, colisão entre entidades, wander de passivos, view.