# Handoff — DM-16 (E0 Sim base: adaptar sim restaurada ao runner novo)

Concluido: task Done com os 5 criterios marcados (nenhum [MANUAL] nesta task).
Codigo: client-godot/sim/{spawner.gd, world.gd} (regra de uma entidade por tile removida); testes novos em client-godot/tests/{test_sim_imath.gd, test_sim_rng.gd, test_sim_world.gd, test_sim_guards.gd} (+ .uid gerados).
AC5: spawner.gd perdeu o parametro `occupied` e o helper _tile_key; world.gd perdeu _build_occupied_tiles e o `occupied` de _pick_free_tile_for_respawn. Varios mobs nascem e fazem respawn no mesmo tile; so tile livre e dentro dos limites continuam exigidos.
AC4/AC5 ganharam guardas por leitura de fonte em test_sim_guards.gd (sem float/randi/randf/Time, sem operador /, sem termo de ocupacao, sem Node/SceneTree, TICKS_PER_SECOND unica), validadas por injecao de violacao: float, occupied e operador / falharam como esperado.
AC2: os 10 valores de rng_seed1.json batem com a fixture (conferidos contra a referencia mulberry32 em JS via node); fixture nao alterada. AC3: imath coberto em positivos, negativos, valores grandes (ate 2^53), quadrados perfeitos e vizinhos, ms_to_ticks e conversao uint32/int32.
Bug corrigido: sim/spawner.gd veio restaurado com aspas escapadas (\") e nao compilava; foi dessuspicionado na restauracao.
Verificado: GODOT_BIN=/mnt/c/godot/Godot_v4.8-stable_win64_console.exe bash tools/test.sh => "60 passou 0 falhou" exit 0 (50 testes novos da sim + os 10 da spike, sem regressao).
Fica para depois (nao bloqueia): nada da sim entra na view ainda (fora de escopo). Nao usei git nem instalei nada.
Commit sugerido:
feat(sim): sim base adaptada ao runner novo, sem regra de uma entidade por tile (DM-16)
