# Duality: action RPG 2D (Godot 4.6.x). Fase atual: MVP do cliente, sem servidor.

## Arquitetura
- client-godot/sim/ é puro: sem Node, SceneTree, Input, Time, randi/randf, nem float em decisões (só inteiros).
- view/ e scenes/ nunca alteram o World: enviam comandos e leem eventos.
- Comandos e eventos são Dictionaries JSON-compatíveis, com 'type' e 'tick'.
- Dados do jogo em client-godot/content/*.json, validados na carga. Sem números de balanceamento no código.
- GDScript tipado. Cenas pequenas. Prefira criar nós por código a editar .tscn grandes à mão.

## Regras de trabalho
- Uma task por sessão. Leia só: este arquivo, a task, a spec citada e os arquivos do escopo.
- Não altere specs, content nem docs/decisions.md sem a task pedir.
- Pode rodar: bash tools/test.sh (com tail). Nunca: git commit/push/reset/checkout/clean,
  instalar addons, abrir o jogo ou processos que não terminam.
- Após 3 tentativas falhas ou ~40 chamadas de ferramenta: pare e escreva o bloqueio em docs/handoff.md.
- Ao terminar: marque só os critérios que passaram; handoff de até 10 linhas com a mensagem de
  commit sugerida. Não faça commit.
- Avaliação visual é do usuário. Não classifique nada como "bonito" ou "fluido".