# Prompt: migrar todo o código para inglês

> Prompt pronto para colar em um agente (OpenCode, Claude Code, etc.).
> Ele foi escrito com o escopo real do repositório `duality-mmorpg`.

---

## Prompt

Você vai trabalhar no repositório `duality-mmorpg`, um MMORPG de ação 3D estilizado em
Godot 4.8 (GDScript, renderer Compatibility, só desktop).

**Objetivo da tarefa:** traduzir para inglês **todo o conteúdo de código** que ainda esteja
em português — comentários, docstrings, strings de log/erro, nomes de variáveis e funções,
chaves de dicionário e rótulos de UI.

### Regra de ouro: o código é inglês, a conversa é português

| Item | Idioma |
|---|---|
| Identificadores (variáveis, funções, classes, constantes, signals, enums) | **Inglês** |
| Comentários e docstrings (`#`, `##`) | **Inglês** |
| Strings de log, erro e `print` | **Inglês** |
| Chaves de dicionário / JSON / fixtures | **Inglês** |
| Rótulos de UI e textos exibidos ao jogador | **Inglês** |
| Documentação (`docs/`, `specs/`, `README.md`, `AGENTS.md`) | **Português do Brasil** (manter) |
| Handoff, decisões, backlog | **Português do Brasil** (manter) |
| Suas respostas e o handoff que você escrever | **Português do Brasil** |

> Importante: `docs/visao.md`, `docs/decisions.md`, `specs/*.md`, `backlog/**` e o
> `AGENTS.md` **continuam em português**. A migração vale para o código, não para a
> documentação do projeto.

### Escopo

Migrate **apenas** estes arquivos (todo o resto do repositório fica intacto):

```
client-godot/sim/**/*.gd
client-godot/adapters/**/*.gd
client-godot/spike/**/*.gd
client-godot/tests/**/*.gd
client-godot/spike/spike.tscn
client-godot/project.godot
client-godot/fixtures/*.json
client-godot/data/*.json
```

Arquivos-chave (têm a maior densidade de comentários em português):

- `client-godot/sim/world.gd` (65 linhas de comentário)
- `client-godot/tests/test_movement.gd` (130)
- `client-godot/spike/spike.gd` (52)
- `client-godot/spike/camera_rig.gd` (38)
- `client-godot/spike/mob_spawner.gd` (33)
- `client-godot/spike/perf_overlay.gd` (28)
- `client-godot/spike/quality_presets.gd` (27)
- `client-godot/sim/astar.gd`, `client-godot/sim/movement.gd`, `client-godot/sim/rng.gd`,
  `client-godot/sim/imath.gd`, `client-godot/sim/spawner.gd`, `client-godot/sim/grid.gd`
- `client-godot/adapters/local_server.gd` (18 acentos — comentários em português)
- `client-godot/tests/test_local_server.gd`, `test_sim_rng.gd`, `test_sim_world.gd`,
  `test_c1.gd`, `test_spike_load.gd`, `test_sim_guards.gd`, `test_sim_imath.gd`,
  `test_combat.gd`, `test_world.gd`, `test_mob_ai.gd`, `test_spawn.gd`, `replay_runner.gd`,
  `run_all.gd`

### O que NÃO traduzir (preserve exatamente)

1. **Nomes de API do Godot e da linguagem** — `Vector3`, `Node3D`, `_ready`, `_process`,
   `queue_free`, `randi`, `Time.get_ticks_msec`, `print`, `preload`, `get_node`,
   `Performance.TIME_FPS`, `MSAA`, `Renderer`, etc. Só traduza o texto em volta deles.
2. **Identificadores já em inglês** — não renomeie nada que já esteja em inglês
   (p.ex. `moved`, `arrived`, `blocked`, `x`, `y`, `dir`, `TICKS_PER_SECOND`).
3. **Literais numéricos, coordenadas e identificadores de grid** — tiles, ids de entidade,
   spawn points, atalhos de teclado.
4. **Diretivas de pré-processamento** — `#`, `##`, `###`, `@export`, `@onready`,
   `@tool`, `# warning_ignore`, `# signal`, `# enum`, `# const`.
5. **Estrutura da simulação** — a regra "GDScript puro, sem Node/SceneTree/Input/Time/randi/randf
   nem float em decisões, entidades por ordem de id" **não pode mudar**. Você só troca o
   idioma do texto; não mexa em nenhuma lógica, algoritmo, assinatura ou ordem de execução.
6. **Comportamento observável** — a saída de `print`/erro pode ser traduzida, mas o
   *significado* e o *formato* devem continuar idênticos.

### Regras de tradução

- Use **inglês técnico natural de código**, não tradução literal do português.
  - `nao duplica` → `does not duplicate` (não "not duplicates")
  - `E idempotente` → `Is idempotent`
  - `Posicoes em subunidades (inteiro)` → `Positions are in subunits (integer)`
  - `o jogador` → `the player`; `da sim` → `of the sim`; `da view` → `of the view`
- **Preserve a intenção técnica**, não só o sentido literal. Comentários sobre
  porquês, invariantes e armadilhas (ex.: "queue_free is deferred: old children still
  count until the end of the frame") são o ativo mais valioso do arquivo — traduza com
  cuidado e não encurte.
- **Consistência de vocabulário.** Use os mesmos termos em todo o projeto. Glossário
  sugerido (ajuste se o projeto já usar outro termo):

  | Português | Inglês |
  |---|---|
  | sim / simulação | sim / simulation |
  | view | view |
  | adaptador / adapter | adapter |
  | tick | tick |
  | entidade | entity |
  | subunidade | subunit |
  | grade / grid | grid |
  | tile | tile |
  | spawnar / spawnado | spawn / spawned |
  | preset | preset |
  | overlay | overlay |
  | spike | spike |
  | mob | mob |
  | jogador | player |
  | melee / corpo a corpo | melee |
  | aggro / raiva | aggro |
  | home (de mob) | home position |
  | guia / waypoint | waypoint |
  | alcance / range | range |
  | colisão | collision |
  | raycast | raycast |
  | preset de qualidade | quality preset |
  | latência | latency |
  | ida e volta / round-trip | round trip |
  | asserção / verifique | assert / checks |
  | lemma | (manter em inglês: lemma) |

- **Identificadores**: se um identificador estiver em português, renomeie para inglês.
  Renomeie em **todos** os pontos de uso (chamadas, referências em strings, `NodePath`
  em `.tscn`, chaves de dicionário, fixtures JSON). Se o identificador for referenciado
  por string em algum lugar (`get_node("...")`, `signal.emit("...")`,
  `CONNECT`/`connect("...")`), atualize a string também — e confira se algum `.tscn`
  ou fixture referencia o nome antigo.
- **Strings**: traduza mensagens de erro e log. Preserve placeholders (`%s`, `%d`,
  `{}`, `%`).
- **Docstrings `##`**: traduza também; o Godot as mostra no editor.
- **Sem acentuação enganosa**: o português do projeto às vezes omite acentos
  (`nao`, `posicao`, `e`). Ao traduzir, escreva inglês **correto e acentuado**
  (`does not`, `position`, `and`).

### Restrições do repositório (obrigatórias)

- **Nunca** execute `git` (add, commit, push, reset, checkout, stash, diff de staging).
  Se precisar, pare e liste o comando exato no handoff, com o motivo.
- **Nunca** instale addons, dependências, nem rode `npm install`.
- **Nunca** abra o jogo ou o editor do Godot. Só rode `bash tools/test.sh` e leia arquivos.
- **Não** crie, renomeie ou apague arquivos do projeto (só edite o conteúdo dos existentes),
  a menos que a spec da task permita. Renomear *identificadores* é permitido; renomear
  *arquivos* não (a não ser que a task autorize).
- **Não** mexa em `docs/`, `specs/`, `backlog/`, `README.md` ou `AGENTS.md` (exceto
  para acrescentar uma linha em `docs/decisions.md`, se fizer sentido registrar a decisão).
- **Uma task por sessão.** Só altere arquivos permitidos.
- Após **3 tentativas falhas** ou **~40 chamadas**, pare e escreva o bloqueio em
  `docs/handoff.md`.

### Procedimento

1. **Levantar o escopo real antes de editar.** Liste todos os arquivos em
   `client-godot/` que contêm texto em português (comentários, strings, identificadores).
   Não confie na lista acima — ela é um ponto de partida. Use um padrão que pegue também
   o português sem acento (ex.: `nao`, `posicao`, `simulacao`, `entidade`, `comando`).
2. **Traduzir por arquivo**, do mais denso ao menos denso. Ao terminar cada arquivo:
   - confira que não sobrou português (`##` e `#` inclusive);
   - confira que não quebrou nenhuma referência cruzada (grep pelo nome antigo e pelo novo);
   - confira que nenhuma diretiva de pré-processamento ou API do Godot foi tocada.
3. **Identificadores**: renomeie em todos os pontos de uso ao mesmo tempo. Faça o grep do
   identificador antigo **antes** de renomear, para saber todos os lugares.
4. **Validação obrigatória**: rode `bash tools/test.sh` (precisa de `GODOT_BIN` apontando
   para o executável do Godot 4.8). O baseline antes da sua mudança é
   `"60 passou 0 falhou"`, exit 0. Depois da migração o resultado deve ser **o mesmo
   número de testes passando**. Se o número cair, algo quebrou — investigue.
   - Se `GODOT_BIN` não estiver definido ou o executável não existir, **não tente
     instalar o Godot**. Rode o que puder (checagem de sintaxe, grep) e registre no
     handoff o comando exato que o dono deve rodar.
5. **Não quebre as guardas de `client-godot/sim/`.** Há testes
   (`client-godot/tests/test_sim_guards.gd`) que leem o **texto-fonte** dos arquivos
   da sim para garantir ausência de `float`, `randi`, `randf`, `Time`, operador `/`,
   `Node`/`SceneTree` e duplicação de `TICKS_PER_SECOND`. Se você renomear ou
   reescrever algo que esses testes farejam por texto, **o teste quebra mesmo com o
   código correto**. Leia `test_sim_guards.gd` antes de tocar em `sim/`, e rode a suíte
   depois de cada arquivo da `sim/`.

### Critérios de aceite

- [ ] Nenhum comentário, docstring, string de log/erro ou rótulo em português
      em `client-godot/` (exceto nomes próprios de API do Godot).
- [ ] Nenhum identificador em português em `client-godot/`.
- [ ] `client-godot/sim/` continua GDScript puro, sem `Node`, `SceneTree`, `Input`,
      `Time`, `randi`, `randf` e sem `float` em decisões; entidades ordenadas por id.
- [ ] `bash tools/test.sh` passa com **60 testes, 0 falhas**, exit 0.
- [ ] `client-godot/project.godot`, `spike.tscn` e os fixtures JSON continuam válidos
      e coerentes com o código.
- [ ] `docs/`, `specs/`, `backlog/`, `README.md` e `AGENTS.md` inalterados.
- [ ] Nenhum arquivo git executado, nenhum addon instalado, nada aberto no editor.

### Entrega

Ao terminar:

1. Escreva `docs/handoff.md` com **no máximo 10 linhas**: o que foi feito, o resultado
   do `tools/test.sh` (com a linha exata de saída), o que ficou pendente (se houver) e a
   **mensagem de commit sugerida** (por exemplo:
   `refactor(i18n): migrar código do projeto para inglês`).
2. Acrescente em `docs/decisions.md` (só acrescentando, nunca reescrevendo histórico) a
   decisão "código em inglês, documentação e comunicação em português do Brasil".
3. **Responda em português do Brasil.**

---

## Notas para quem vai usar este prompt

**Por que esse prompt funciona bem aqui:**

- O escopo real é pequeno (~35 arquivos `.gd`), mas a densidade de português é alta —
  a lista de arquivos por número de comentários foi levantada do repositório.
- O bloco "O que NÃO traduzir" existe porque o projeto usa `sim`, `view`, `adapter`,
  `tick`, `preset`, `overlay` como vocabulário técnico já consolidado. Traduzir
  "simulação" para "simulation" em um arquivo e deixar "sim" em outro cria confusão.
- O aviso sobre `test_sim_guards.gd` é o ponto mais crítico: existe um teste que
  **inspeciona o texto-fonte** dos arquivos da `sim/`. Traduzir um comentário pode
  fazer o teste passar/falhar por reasons que não são de lógica.
- O baseline de "60 passou 0 falhou" permite detectar regressão de comportamento.

**Ajustes que talvez você queira:**

- Se quiser manter os `print` de debug em português (só comentários em inglês), troque
  a linha "Strings de log, erro e `print`" na tabela do "Regra de ouro" e remova o
  item correspondente da seção "O que NÃO traduzir" (nº 6).
- Se quiser traduzir também a documentação, troque as três linhas do "Regra de ouro"
  sobre `docs/`, `specs/`, `backlog/` e adicione esses caminhos ao bloco "Escopo".
- Se o agente não tiver acesso a `GODOT_BIN`, inclua o caminho explícito do executável
  no prompt, ou o passo 4 vira "não rode testes; registre no handoff".
