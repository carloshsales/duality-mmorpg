# Handoff DM-10 (C5a Sim)
- Status: implementação no escopo; testes NÃO executados (bloqueio de ambiente, 3 tentativas).
- Feito: `sim/damage.gd` (max(1, atk*100/(100+def), int)); `sim/combat.gd`; `world.gd` comando `attack` (persegue até attack_range, intervalo em ticks, eventos attacked/damaged/died+killer_id), rejeições target_not_found/invalid_target/target_dead; `move_to` cancela ataque; passivo atacado retalia para chase.
- Ordem/morte: combate do jogador antes da fase de mobs; mob morto não age; morte por combate marca dead/hp=0 e agenda respawn (hp restaurado no respawn).
- Teste/fixture: `tests/test_combat.gd` + `fixtures/combat_player.json` criados (inclui mismatch). Sem evidência de execução.
- Bloqueio: `bash tools/test.sh` falhou porque `GODOT_BIN=C:\caminho\Godot_v4.8-stable_win64_console.exe` não existe e não há godot no PATH.
- Critérios DM-10 não marcados. Sem git/commit. Arquivos: sim/damage.gd, sim/combat.gd, sim/world.gd, sim/spawner.gd(restaurado original), tests/test_combat.gd, fixtures/combat_player.json.
- Commit sugerido: `feat(sim): add player attack damage and combat fixture (DM-10)`
- Dono: ajustar GODOT_BIN real e rodar `bash tools/test.sh`; depois git add/commit/push.
