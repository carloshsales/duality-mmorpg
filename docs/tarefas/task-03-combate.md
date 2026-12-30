# Task 3 — Combate: ataque básico, dano, mobs e esquiva

Sessão nova. Código em inglês; esta task e a conversa em pt-BR. Vale o `AGENTS.md`: uma task por sessão, só os arquivos permitidos, `bash tools/test.sh` como única forma de rodar, handoff e commit no fim.

## Leia antes de começar

- `AGENTS.md`
- `docs/pre-alpha.md`: seções Números, Combate, Mobs e mapa, Arquitetura
- `docs/decisoes.md`
- `docs/handoff.md`: o que a task 2 entregou
- `client-godot/sim/`: `world.gd`, `movement.gd`, `grid.gd`, `rng.gd`, `imath.gd`

## Base que já existe (task 2, commit 39c0c90)

`SimWorld.new(seed)` com `step()` que devolve os eventos do tick, `submit_command(cmd)`, `add_entity(id, x, y, speed, radius)`, comando `move` com direção persistente, eventos `moved` e `command_rejected`, tick 20/s, mapa 100 × 100 tiles, jogador id 1 no centro da borda sul (50000, 99500). Módulos por `preload`, sem `class_name`, todos `extends RefCounted`. Não há A* nem adaptador; a view segue com o movimento temporário.

## Objetivo

O jogador luta contra os 3 tipos de mob dentro da sim, e a esquiva funciona. Tudo na sim, com testes no runner headless. A view e o adaptador não entram nesta task.

## O que entregar

1. **Ataque básico do jogador**: 100% do ataque a cada 1000 ms, alcance de 1 m, alvo = inimigo mais próximo no arco de 90° à frente. Sem crítico, precisão ou bloqueio.
2. **Dano**: ataque × 1000 ÷ (1000 + defesa), mínimo 1.
3. **Mobs**: Limo, Lobo e Brutamontes com os números da tabela de `docs/pre-alpha.md`, mais aggro, leash, respawn e a distribuição no mapa.
4. **Esquiva**: rola 3 m em 400 ms na direção do movimento (ou para onde o personagem olha, se parado), i-frames nos primeiros 300 ms, recarga de 10 s, sem recurso; durante o rolamento não ataca.
5. **Morte do jogador**: volta ao spawn, sem penalidade.

## Decisões do dono para esta task

- **Alcance do golpe dos mobs**: 1000 subunidades (1 m), centro a centro, igual ao golpe básico do jogador. Vale para o Limo, o Lobo e para o Brutamontes disparar o golpe em área.
- **Golpe em área do Brutamontes**: círculo de raio 2500 subunidades (2,5 m) centrado no próprio mob, igual à skill B do Colosso. O aviso de 800 ms faz parte do intervalo de 2500 ms, que conta do início de um golpe ao início do seguinte.
- **Rochas**: entram agora, sem A*. Cerca de 20 rochas de 1 tile cada, em posições fixas (não sorteadas). Mobs e jogador vão em linha reta e deslizam nas rochas, como `movement.gd` já faz. Um mob pode prender-se se o alvo ficar exatamente atrás de uma rocha; isso é aceito nesta task.

## Convenções que esta task fixa

- Distâncias são medidas centro a centro.
- Defesa dos mobs: 0 (a tabela não traz).
- Aggro: distância entre o mob e o jogador. Leash: distância entre o mob e a sua posição inicial. Ao passar do leash, o mob perde o aggro, recupera a vida toda e volta à posição inicial; enquanto volta, não faz aggro de novo.
- Limo: passivo e sem aggro; revida quando é atacado e persegue o jogador. A tabela traz leash "—", então não há limite de distância; quando o reset de luta da seção Cura entrar, ele volta para casa como os demais.
- Respawn: depois de morto, o mob fica fora de combate pelo tempo da tabela e volta à posição inicial com a vida cheia.
- Morte do jogador: volta ao spawn com a vida cheia; todo mob que o perseguia perde o aggro e volta à posição inicial.
- Olhar do personagem: última direção de movimento comandada. É o que define "à frente" no arco de 90° e a direção da esquiva quando o personagem está parado.
- Empate na escolha do alvo: vence o menor id.
- Faixas do mapa (y cresce para o sul): limos de y = 70000 a 100000, 8 grupos de 3; lobos de y = 25000 a 70000, 6 grupos de 3; brutamontes de y = 0 a 25000, 4 grupos de 2. O layout exato dos grupos é livre, fixo nos dados.
- Rochas: nunca encostam uma na outra (para não formar parede), nunca no spawn, nunca em cima da posição inicial de um mob e nenhuma nos 25 m do norte (faixa dos Brutamontes e arena do Colosso, que é da task 7).

## Fora desta task

- Skills, ultimate e passiva (task 5).
- Itens e drops (task 6).
- Boss (task 7).
- Automático (task 8).
- Painel de poder (task 9).
- Regeneração e poções do jogador, e o reset de luta da seção Cura.
- XP: o valor da tabela fica nos dados do mob, mas conceder XP e subir de nível é a task 4.
- View e adaptador.

## Regras da sim

GDScript puro em `client-godot/sim/`, sem Node, SceneTree, Input, Time, randi ou randf; só int em decisões; RNG com semente; entidades por ordem de id, sem iterar Dictionary para decidir; divisão e módulo só por `imath`; durações em ms nos dados, convertidas em ticks; posição em subunidades (1 tile = 1000); comandos e eventos são Dictionaries com `type` e `tick`.

`tests/test_sim_guards.gd` varre todo `res://sim` e reprova `/`, `%`, literais float, palavras como `Vector`, `Node` e `Time`, chamadas como `round` e `sqrt`, laços fora de `range()` ou de Array declarado, e mais de uma definição de `TICKS_PER_SECOND`. Todo código novo passa por ele.

## Arquivos permitidos

`client-godot/sim/**`, `client-godot/tests/**` e `docs/handoff.md`. Qualquer outro arquivo, pare e pergunte. Esta task (`docs/tarefas/task-03-combate.md`) é só leitura para a sessão.

No commit, inclua só o que foi criado ou alterado nesta task: o `project.godot` modificado e os `.gd.uid` fora do commit continuam pendentes de decisão do dono.

## Pronto

- Testes novos cobrindo: fórmula do dano com defesa e mínimo 1; escolha do alvo e intervalo do golpe; esquiva com distância, i-frames, recarga e bloqueio do ataque; aggro, leash e respawn de cada mob; aviso e área do Brutamontes; morte do jogador; rochas; determinismo com a mesma semente.
- `bash tools/test.sh` com 0 falhas.
- Revisão do subagente `revisor`.
- `docs/handoff.md` atualizado, com o resumo dos testes e a mensagem do commit.
- Commit e push na `main`.

Se aparecer dúvida de escopo, dado de jogo ou arquitetura que não esteja aqui nem em `docs/pre-alpha.md`, pare e pergunte ao dono.
