# 30 — Cliente MVP (sem servidor)

Godot 4.8-stable (fixado). Windows primeiro. Sem servidor, sem rede.

## Estrutura (client-godot/)
sim/ (puro) · adapters/ · view/ · tests/ · fixtures/ ; tools/test.sh na raiz.
Dependência: view -> adapters -> sim. Nunca o contrário.

## Regras da sim (sim/)
- Só int. Proibido: float em decisão, randi/randf, Time, Input, Node/SceneTree.
- Nunca iterar Dictionary para decidir nada: usar Arrays ordenados por id.
- Divisão e módulo de negativos só via sim/imath.gd (piso definido). Nunca `/` ou `%` direto com sinal.
- RNG: mulberry32, estado uint32. Máscara & 0xFFFFFFFF após cada operação. Produto de dois uint32 é seguro porque o int de 64 bits dá a volta e a máscara preserva os 32 bits baixos.
- Tick: TICKS_PER_SECOND = 10, constante única. Durações em ms nos dados, convertidas por helper (ms * tps / 1000, arredondando para cima).
- Comandos e eventos: Dictionary JSON-compatível com "type" e "tick". Posição como x,y inteiros (sem Vector2).
- Entidades por ordem de id. Uma entidade por tile.

## Grade e A*
- 8 direções. Ordem fixa de vizinhos: N, NE, L, SE, S, SO, O, NO.
- Diagonal só se as duas ortogonais adjacentes estiverem livres de parede (sem cortar quina).
- Custo 10 ortogonal, 14 diagonal.
- Desempate: menor f, depois menor h, depois menor índice de tile (y * largura + x).
- Sem caminho: array vazio.

## Fixtures
JSON em client-godot/fixtures/: { seed, map, commands, expected_events }. São o critério de aceite do porte futuro.

## Fora de escopo do marco C0-C3
Mobs, combate, loot, inventário, persistência, arte, rede.