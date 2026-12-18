# Duality: action RPG 2D (Godot 4.6.x). Fase atual: MVP do cliente, sem servidor.

## Arquitetura
- client-godot/sim/ é puro: sem Node, SceneTree, Input, Time, randi/randf, nem float em decisões (só inteiros).
- view/ e scenes/ nunca alteram o World: enviam comandos e leem eventos.
- Comandos e eventos são Dictionaries JSON-compatíveis, com 'type' e 'tick'.
- Dados do jogo em client-godot/content/*.json, validados na carga. Sem números de balanceamento no código.
- GDScript tipado. Cenas pequenas. Prefira criar nós por código a editar .tscn grandes à mão.

## Estado atual
- Godot 4.8-stable fixado. Prefixo do Backlog: DM. Tasks DM-1 a DM-4 = C0 a C3.
- Git, add, commit, push e comandos npm: sempre o dono, mediante pedido do agente no handoff.

## Regras de trabalho
- Uma task por sessão. Leia só: este arquivo, a task, a spec citada e os arquivos do escopo.
- Não altere specs, content nem docs/decisions.md sem a task pedir.
- Pode rodar: bash tools/test.sh (com tail). Nunca: git commit/push/reset/checkout/clean,
  instalar addons, abrir o jogo ou processos que não terminam.
- Após 3 tentativas falhas ou ~40 chamadas de ferramenta: pare e escreva o bloqueio em docs/handoff.md.
- Ao terminar: marque só os critérios que passaram; handoff de até 10 linhas com a mensagem de
  commit sugerida. Não faça commit.
- Avaliação visual é do usuário. Não classifique nada como "bonito" ou "fluido".

<!-- BACKLOG.MD GUIDELINES START -->
<!-- backlog.md-instructions-version: 1.57.4 -->
<CRITICAL_INSTRUCTION>

## Backlog.md Workflow

This project uses Backlog.md for task and project management.

**At the beginning of each conversation in this project, run `backlog instructions overview` before answering or taking action. Re-read it only if you have not read it yet in the current conversation.**

Use the overview to decide whether to search, read, create, or update Backlog tasks.

Before task lifecycle actions, read the matching detailed guide:
- `backlog instructions task-creation` before creating or splitting tasks
- `backlog instructions task-execution` before planning, changing status or assignee, adding a plan or implementation notes, or implementing task work
- `backlog instructions task-finalization` before checking acceptance criteria, writing final summaries, or moving tasks to terminal statuses

Use `backlog <command> --help` before running unfamiliar commands. Help shows options, fields, and examples.

Do not edit Backlog task, draft, document, decision, or milestone markdown files directly. Use the `backlog` CLI so metadata, relationships, and history stay consistent.

</CRITICAL_INSTRUCTION>
<!-- BACKLOG.MD GUIDELINES END -->

## Comandos e git
- O agente nunca executa git (add, commit, push, reset, checkout, stash) nem npm/instalação de dependências.
- Quando precisar de um desses comandos, o agente PARA e escreve o comando exato no handoff, com o motivo. Quem executa é o dono do projeto.
- O agente roda apenas tools/test.sh e leitura de arquivos.
- Ao terminar: handoff de até 10 linhas com a mensagem de commit sugerida e a lista de arquivos alterados, para o dono rodar `git add` dos arquivos certos.
- Critérios [MANUAL] são só do dono. O agente nunca os marca.

## Arte provisória
Ordem de preferência:
1. Formas básicas do Godot, feitas por código: no 2D, _draw() e Polygon2D; no 3D, MeshInstance3D com BoxMesh, CapsuleMesh, CylinderMesh e SphereMesh. Cor sólida por papel, sem textura.
2. Blender só se a task tiver o rótulo "blender" e a forma não puder ser feita com o item 1, ou se a task for de validar o pipeline. Só primitivas, sem rig e sem animação, no máximo 3 modelos por task, no máximo 1 captura por modelo, exportar .glb em client-godot/assets/models/.
3. Nunca usar geradores externos (Meshy, Tripo, Sketchfab, Polyhaven) nem baixar assets.
- No Blender, se pedir "commit" ou "revert" de preview, parar e avisar o dono. Trust Agent Scripts fica desligado.
- Parar e escrever o bloqueio no handoff após 3 tentativas falhas ou ~25 chamadas.