# 02 — Sim base

GDScript puro em client-godot/sim/: sem Node, SceneTree, Input, Time, randi, randf nem float em decisões. Só int.
- Nunca iterar Dictionary para decidir; entidades por ordem de id.
- Divisão e módulo de negativos só via sim/imath.gd.
- RNG mulberry32, estado uint32, máscara & 0xFFFFFFFF a cada operação.
- Tick: TICKS_PER_SECOND = 10, constante única. Durações nos dados em ms, convertidas em ticks.
- Posição em subunidades inteiras (UNITS_PER_TILE = 1000). Movimento livre; a grade é só navegação.
- Sem regra de uma entidade por tile.
- Comandos e eventos: Dictionaries JSON-compatíveis com "type" e "tick".