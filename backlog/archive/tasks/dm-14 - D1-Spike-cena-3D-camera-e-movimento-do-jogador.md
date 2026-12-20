---
id: DM-14
title: 'D1 Spike: cena 3D, camera e movimento do jogador'
status: Done
assignee: []
created_date: '2026-12-18T12:10:19Z'
updated_date: '2026-12-20T13:30:00Z'
labels:
  - view
dependencies: []
priority: high
ordinal: 2000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Cena de teste conforme specs/01-spike-visual.md: terreno, obstaculos, jogador com WASD relativo a camera, camera de terceira pessoa com rotacao e zoom. Arte provisoria: so formas basicas do Godot. Arquivos permitidos: client-godot/spike/spike.tscn, spike.gd, camera_rig.gd, player_view.gd, client-godot/tests/test_spike_load.gd. Fora de escopo: mobs, overlay, presets.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 A cena carrega em teste headless sem erro
- [x] #2 [MANUAL] WASD move o jogador na direcao da camera
- [x] #3 [MANUAL] Arrastar o mouse gira a camera e a roda aplica zoom com limites
- [x] #4 [MANUAL] Camera nao atravessa o terreno
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Criados os 5 arquivos permitidos: client-godot/spike/spike.tscn, spike.gd, camera_rig.gd, player_view.gd e client-godot/tests/test_spike_load.gd.

spike.tscn: Node3D raiz com script spike.gd e os nos CameraRig (camera_rig.gd) e Player (player_view.gd). O conteudo (terreno, obstaculos, luz, camera) e montado por codigo no spike.gd, para o teste headless poder reconstruir a cena sem depender do ciclo de vida da arvore.

spike.gd: construir() (publico, idempotente, chamado pelo _ready() e pelo teste) monta terreno BoxMesh 120x120 com StaticBody3D de colisao, 6 obstaculos BoxMesh com base no chao e StaticBody3D cada, DirectionalLight3D com sombra, WorldEnvironment e o rig de camera. O vinculo player.camera_rig = CameraRig e feito por codigo: o NodePath do .tscn nao e convertido para a propriedade tipada.

camera_rig.gd: yaw por arrasto do mouse (botao direito), pitch de 5 a 70 graus (positivo = camera acima do alvo olhando para baixo), zoom na roda entre 3 e 12 m, offset da camera calculado direto de yaw/pitch (sem depender de Basis, que invertia o sinal do pitch), raycast contra os corpos estaticos que encurta a distancia quando ha obstaculo e clamp de altura minima (y >= 0.6) para nunca entrar no terreno. Expoe base_dir(), base_direita() e distancia_atual(). A base da camera e montada com Basis.looking_at(-offset, UP), de modo que a frente real da camera (-Z) aponta sempre para o jogador.

player_view.gd: capsule (CapsuleMesh 0.4/1.8, cor solida), velocidade 6 m/s com aceleracao de 12 m/s2, direcao de movimento relativa a camera (W = frente, D = direita da camera), rotacao do corpo na direcao do movimento.

test_spike_load.gd: 5 testes headless (cena carrega; terreno e obstaculos; player ligado ao rig; zoom com limites; jogador com CapsuleMesh). Como o runner roda em modo --script, o _ready() da arvore nao dispara, por isso o teste chama construir() explicitamente.

Verificacao: GODOT_BIN=/mnt/c/godot/Godot_v4.8-stable_win64_console.exe bash tools/test.sh => "6 passou 0 falhou" exit 0. A cena tambem roda como main_scene por 300 frames headless (--quit-after 300) sem erro nem warning.

Validacao de runtime feita com um script temporario (removido depois, nao faz parte da task) que rodou a cena dentro da arvore e checou 9 pontos, todos OK: W segue base_dir(), D segue base_direita(), arrasto do mouse muda yaw e pitch, zoom respeita 3 e 12 m, camera nunca abaixo de y=0, camera acima do alvo, e camera encurta de 12 m para 2.89 m diante de um obstaculo.

Limites conhecidos: project.godot nao era arquivo permitido, entao run/main_scene continua apontando para res://view/main.tscn (que nao existe). Para o dono abrir a cena: "godot --path client-godot res://spike/spike.tscn". Os criterios 2, 3 e 4 sao [MANUAL] e ficaram para o dono.

Correcoes apos o retorno do dono (a cena abria, mas WASD nao funcionava e o arrasto devia ser com o botao direito):
- O movimento usava as acoes ui_* (ui_up/ui_down/ui_left/ui_right), que no Godot respondem as setas do teclado e ao gamepad, nao a W/A/S/D. Como nao ha secao [input] no project.godot, o WASD nao tinha mapeamento nenhum e o jogador nao andava.
- player_view.gd passou a ler W/A/S/D por codigo fisico (Input.is_physical_key_pressed), sem depender de acoes configuradas: funciona em qualquer layout de teclado e nao exige mexer no project.godot (que nao era arquivo permitido nesta task).
- camera_rig.gd passou a arrastar apenas com MOUSE_BUTTON_RIGHT (o botao esquerdo fica livre); o botao direito so inicia o arrasto, o esquerdo nao gira nada.
- test_spike_load.gd ganhou 2 testes: WASD nas 4 direcoes (via Input.parse_input_event, conferindo contra base_dir/base_direita) e arrasto somente com o botao direito (o esquerdo nao pode girar).
- Suite: "8 passou 0 falhou" exit 0. Runtime validado com script temporario (removido): W/D/S/A seguem a camera, botao direito gira e o esquerdo nao, soltar o botao para o arrasto, a camera segue o jogador mantendo 7 m, e as teclas N e P da DM-15 continuam funcionando na mesma cena.

Segunda correcao apos o retorno do dono: W ia para tras e S para frente.
- Causa: o look_at da camera usava use_model_front = true, que alinha o +Z do modelo com o alvo. A frente real de uma Camera3D e o -Z do modelo, entao a camera ficava de costas para o jogador e o W andava para longe do que se via na tela. Pior: fora da arvore (teste headless) o look_at nem vale, e a base era montada com Basis.from_euler, tambem invertida.
- camera_rig.gd: a base da camera passou a ser montada com Basis.looking_at(-offset, Vector3.UP), usando o mesmo offset que posiciona a camera. Assim o -Z (frente da camera) aponta sempre para o jogador, dentro e fora da arvore, e o +X fica para a direita.
- base_dir() e base_direita() passaram a ser derivadas da orientacao real da camera (global_transform dentro da arvore, transform fora dela), e nao mais do yaw. Assim o W segue exatamente o que se ve na tela.
- Consequencia colateral corrigida: a direita da camera era invertida (D ia para a esquerda). Com a base correta, base_direita() e o +X da camera coincidem.
- test_spike_load.gd ganhou 2 testes: a camera olha para o jogador e base_dir() e a frente da camera. Suite: "10 passou 0 falhou" exit 0.
- Runtime validado na arvore real (script temporario removido): a camera olha para o jogador, W frente, S tras, D direita e A esquerda batem com base_dir/base_direita, o resultado se mantem depois de girar a camera e a camera continua olhando para o jogador mesmo encurtada por obstaculo.

Validacao do dono (criterios 2, 3 e 4 confirmados manualmente pelo dono apos a segunda correcao): "tudo certo". Os tres criterios [MANUAL] foram marcados pelo dono e a task passou para Done.
<!-- SECTION:NOTES:BEND -->
