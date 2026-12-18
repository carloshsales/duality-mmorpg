# 33 — Combate básico (sim)

Unidades, inteiros, RNG e fixtures: como em 30, 31 e 32. Sem skills nesta etapa.

## Stats (inteiros, nos dados)
- Entidade: hp_max, ataque, defesa, attack_interval_ms, attack_range (subunidades).
- hp atual na entidade. Morto = hp 0.

## Dano
- dano = max(1, ataque * 100 / (100 + defesa)), divisão inteira. Sem crítico, sem erro, sem RNG nesta etapa.
- Fórmula em um só lugar (sim/damage.gd), pensada para ser trocada no balanceamento.

## Comando do jogador
- attack {entity_id, target_id}: persegue até attack_range e ataca a cada attack_interval (convertido em ticks).
- Rejeitado com command_rejected se alvo inexistente, morto ou é o próprio jogador.
- move_to cancela o ataque em curso. Alvo morto ou fora de leash do jogador encerra o ataque.

## Ordem dentro do tick
- Entidades por ordem de id. Uma entidade morta neste tick por id menor não age depois.
- Morte é resolvida na hora (hp 0 e evento died), sem fila.

## Mobs
- Passivo atacado: vira chase contra o atacante (retaliação), com as regras de leash do 32.
- Agressivo em attack_range ataca a cada attack_interval.
- Morte de mob: evento died {entity_id, killer_id}, respawn como no 32.

## Jogador
- Morte: evento player_died, volta ao ponto de spawn do mapa com hp cheio após 3000 ms (em ticks), sem penalidade.
- Durante o respawn não recebe nem causa dano e não recebe comandos de ataque.

## Eventos
- attacked {source_id, target_id}; damaged {target_id, source_id, amount, hp}; died; player_respawned.

## Fora de escopo
Skills, sangramento, berserk, crítico, loot, XP, inventário, árvore de habilidades, colisão entre entidades, view.