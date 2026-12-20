# AGENTS.md — Duality

MMORPG de ação 3D estilizado, só desktop, Godot 4.8 (GDScript), renderer Compatibility. Leia docs/visao.md e a spec da task. Responda em português do Brasil.

## Regras do agente
- Nunca execute git (add, commit, push, reset, checkout, stash) nem npm ou instalação de dependências. Quando precisar, pare e escreva o comando exato no handoff, com o motivo.
- Nunca abra o jogo nem o editor. Só rode `bash tools/test.sh` (exige GODOT_BIN) e leia arquivos.
- Nunca instale addons.
- Uma task por sessão. Só altere os arquivos permitidos pela task.
- Após 3 tentativas falhas ou ~40 chamadas, pare e escreva o bloqueio em docs/handoff.md.
- Ao terminar, marque só os critérios que passaram. Critérios [MANUAL] são só do dono, nunca os marque.
- Liste no handoff tudo o que for [MANUAL] na ordem correta para o usuário aplicar (passo a passo, na sequência em que deve ser feito), com os caminhos dos arquivos involved.
- Handoff em docs/handoff.md com até 10 linhas e a mensagem de commit sugerida. docs/decisions.md é só de acrescentar.

## Arte provisória
1. Formas básicas do Godot por código (BoxMesh, CapsuleMesh, CylinderMesh, SphereMesh), cor sólida por papel, sem textura.
2. Blender via MCP só se a task tiver o rótulo "blender": só primitivas, sem rig e sem animação, no máximo 3 modelos por task, 1 captura por modelo, exportar .glb em client-godot/assets/models/.
3. Nunca usar geradores externos nem baixar assets.

## Estrutura
client-godot/ (projeto Godot) · docs/ · specs/ · tools/test.sh · backlog/ (prefixo DM).

## Simulação (quando existir, em client-godot/sim/)
GDScript puro: sem Node, SceneTree, Input, Time, randi, randf nem float em decisões. Só int, RNG com semente, entidades por ordem de id. Dependência: view -> adapters -> sim.