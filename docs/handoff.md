DM-3 (C2 Sim: world movimento/replay) - implementado, testes não executados (GODOT_BIN ausente).
- Alterados (permitidos): client-godot/sim/world.gd; client-godot/tests/test_world.gd; client-godot/tests/replay_runner.gd; client-godot/fixtures/move_basic.json.
- world.gd: SimWorld.step() tick fixo (TICKS_PER_SECOND=10), move_to via A*, cooldown por IMath.ms_to_ticks(ms, tps), 1 entidade/tile, conflito (menor id vence / outro recebe move_blocked occupied), tick inválido => command_rejected(reason=invalid_tick).
- replay_runner.gd: carrega fixture JSON, executa passos, compara expected_events e falha em divergência; valida type/tick e compatibilidade JSON.
- move_basic.json: entidade id=1 (0,0) speed 100ms/tile move_to (2,0) => moved ticks 0 e 1.
- test_world.gd cobre AC1-AC7 (movimento tick-a-tick, ms->ticks, conflito, tick inválido, determinismo 2x, fixture passa + adulterada falha, eventos JSON-compativeis).
- Bloqueio de validação: `bash tools/test.sh` retornou "ERRO: GODOT_BIN nao definido..." (ambiente sem Godot). ACs não marcados.
- Comando p/ dono validar: definir GODOT_BIN e rodar `bash tools/test.sh` (tail já usado no runner).
- Commit sugerido: "DM-3: sim world com move_to, conflitos e replay fixture"
- Arquivos p/ git add (dono): client-godot/sim/world.gd client-godot/tests/test_world.gd client-godot/tests/replay_runner.gd client-godot/fixtures/move_basic.json docs/handoff.md
