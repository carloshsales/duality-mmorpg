# Handoff — 29/12/2026

Feito: cena principal `client-godot/scenes/main.tscn` (terreno 100 × 100 m, 6 blocos, cápsula, luz e ambiente), definida em `project.godot` com as ações WASD; `view/player.gd` (movimento temporário, 5 m/s relativo à câmera) e `view/third_person_camera.gd` (segue, olha, mouse livre, inclinação de −10° a 75°).
Testes novos: `test_main_scene.gd`, `test_third_person_camera.gd`, `test_player_movement.gd`. Os testes rodam antes de a raiz entrar na árvore, então chamam os callbacks dos nós; a cena não é executada na árvore e `_ready` (captura do mouse) fica sem teste.
Decisão do dono: sem colisão na view por enquanto. Os blocos não bloqueiam o jogador, a câmera passa por eles e não há limite de mapa; posição e orientação do jogador são provisórias. A colisão fica para a sim, como o dono escolheu; o limite de mapa não foi decidido.
Gate: `git show` e `git remote -v` foram negados; um `Remove-Item` (teste temporário que eu tinha criado) rodou sem pedir aprovação.
Pendente: `README.md` ainda é o antigo; `docs/decisoes.md` não registra a decisão de colisão (fora dos arquivos permitidos); guarda de `get_node` nos scripts da view; para o dono decidir: teste automático do próprio runner, tempo máximo de execução e como verificar a cena rodando na árvore.
Próxima task, em sessão nova: sim (grade, RNG, `imath`, mundo, movimento, tick).
Testes: `bash tools/test.sh` → 9 passou 0 falhou.
Commit: feat: cena principal com camera em terceira pessoa e movimento WASD
