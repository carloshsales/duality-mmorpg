# 31 — Movimento livre (sim)

Substitui as regras de grade de 30-cliente-mvp.md apenas no que contradiz abaixo. Regras de inteiros, RNG e fixtures continuam valendo.

## Unidades
- UNITS_PER_TILE = 1000. Posição x,y é int em subunidades. Constante única em sim/.
- Velocidade nos dados em milésimos de tile por segundo. Subunidades por tick = velocidade / TICKS_PER_SECOND (divisão inteira, definida no helper).

## Passo de movimento (por tick)
- Vetor até o waypoint (dx,dy). dist = isqrt(dx*dx + dy*dy), isqrt inteiro e determinístico (Newton).
- Se dist <= passo: chega ao waypoint. Senão: pos += div_trunc(dx*passo, dist), div_trunc(dy*passo, dist).
- div_trunc (truncamento para zero) é helper novo em imath, para o movimento ser simétrico entre direções. imath.floor_div continua existindo.

## Colisão com parede
- Entidade é círculo de raio R (subunidades, dado por tipo de entidade). Tiles bloqueados são quadrados.
- Teste de posição: para cada tile bloqueado na vizinhança, ponto mais próximo do quadrado ao centro; bloqueado se distância ao quadrado < R*R.
- Deslizamento: tenta aplicar o passo em x, depois em y, cada eixo testado separado.

## Caminho
- A* em tiles (já existente) do tile atual ao tile do destino. Waypoints = centros dos tiles.
- Suavização gulosa por linha de visão: a partir do ponto atual, escolhe o waypoint mais distante com linha livre. A linha livre é testada amostrando o segmento a cada 250 subunidades com o teste de colisão do círculo.
- Destino final é o ponto clicado, se livre. Se o ponto estiver em parede, o comando é rejeitado com motivo.

## Direção (8 lados, sem atan2)
- Sobre o vetor de movimento: se |dy|*1000 < |dx|*414 é horizontal, senão se |dx|*1000 < |dy|*414 é vertical, senão diagonal. Índice 0..7 por tabela.

## Comandos e eventos
- move_to {entity_id, x, y} agora em subunidades (mudança de contrato).
- Eventos: moved {entity_id, x, y, dir} a cada tick, arrived {entity_id}, move_blocked {entity_id} se sem progresso por 5 ticks, command_rejected.
- Sem colisão entre entidades (decisão a confirmar).

## Fora de escopo
Colisão entre entidades, relevo, perspectiva, arte.