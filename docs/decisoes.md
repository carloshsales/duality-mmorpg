# Decisões — pré-alpha

27/12/2026. Decisões desta fase. O histórico anterior (fase 3D e fase 2D) está na tag `pre-reinicio-2-2026-12`.

## Escopo e produto

- D01 — Pré-alpha local, um jogador, sem rede e sem servidor. Servidor e linguagem dele serão decididos depois da base do cliente pronta.
- D02 — Objetivo do pré-alpha: progressão e poder.
- D03 — Sistemas dentro: combate com esquiva, 1 boss, itens por raridade, pontos de atributo, automático.
- D04 — Fora: facções, PvP, worldboss, castelos, guildas, economia, crafting, melhoria, codex, pets, sistema de relíquias, segunda classe, projéteis, save.
- D05 — Sem save nesta fase; save entra quando o dono pedir, para testes.
- D06 — Nível máximo indefinido; curva de XP em dados.
- D07 — 6 skills, 1 ultimate, 1 passiva; árvore única para todos, 4 galhos, um atributo básico por galho; respec grátis.
- D08 — 4 atributos básicos; nomes e efeitos serão definidos em task de design.
- D09 — 7 raridades (comum, incomum, raro, épico, lendário, mítico, angelical) e 12 slots (arma, arma secundária, capacete, peito, luva, bota, colar, anéis, braceletes, brincos, amuleto, relíquia).
- D10 — Automático é política na sim; o cliente só envia a configuração. Não há redução de dano, de XP nem de drops, nem outra penalidade artificial: é um conforto para o jogador. A desvantagem é natural, porque a política é mais simples que o jogador (rotação aleatória no boss). Desliga após 3 mortes. Não esquiva e não corre: fica no local, só se move até 3000 subunidades (3 tiles) para alcançar o alvo e ataca apenas mobs, sempre o mais próximo. Cada skill tem uma chave de uso no automático, como no MIR4: ligadas são usadas no modo automático, desligadas só manualmente. A ultimate nunca é usada no automático. O ataque básico é usado sempre, mesmo com todas as skills desligadas.
- D11 — Morte PvE: volta ao spawn, sem penalidade.

## Técnica

- D12 — Godot 4.8 estável, renderer Compatibility, Windows desktop.
- D13 — Nada além da Godot Engine: sem addons, sem Blender, sem assets externos; arte por formas básicas.
- D14 — Código em inglês; documentação e conversa em pt-BR.
- D15 — Sim em GDScript puro e determinística: só int, RNG com semente, entidades por ordem de id, `imath` para divisão e módulo de negativos, durações em ms convertidas em ticks.
- D16 — Posição em subunidades inteiras (1 tile = 1000), movimento livre, sem regra de uma entidade por tile; sim em plano 2D.
- D17 — Comandos e eventos como Dictionaries com `type` e `tick`; adaptador com `send_command` e `events` entre view e sim; dependência view → adapters → sim.
- D18 — Modificadores de poder `flat`, `increased`, `more`, com `scope` e `duration` opcionais.

## Processo

- D19 — Base nova: tag com tudo o que existia, código do zero, tasks e docs recriados.
- D20 — Uma task por sessão, sempre em sessão nova; ao terminar, handoff e encerrar.
- D21 — Agentes no nível 1: subagentes lançados pelo agente principal, sob demanda. Liberados: `revisor` (só leitura) e `explore`. Sem orquestrador e sem automações.
- D22 — Verificação: `bash tools/test.sh` é a única forma de rodar algo; só se declara pronto com 0 falhas e o resumo colado no handoff. Decisões de direção voltam ao dono como pergunta.

## Revisão de 29/12

- D23 — Pontos de árvore: 1 por nível no pré-alpha; o ponto compra nós, e cada nó de atributo dá +5 a um atributo à escolha. Depois do alpha, pontos de árvore também vêm de drops de bosses e de eventos, nos moldes do Daevanion do Aion 2.
- D24 — Nomes dos 4 atributos: escolha do agente na task de design, sem consultar o dono. Efeitos e distribuição das skills continuam pendentes.
- D25 — Boss em três fases por vida: 100% (ataques simples e uma skill em linha reta), 60% (linha reta e mais uma skill em área pequena, de rotação simples), 25% (dano sobe, defesa sobe um pouco, entra a skill de arena inteira com pontos seguros, ativada aos 25% e de novo aos 5%).
- D26 — Esquiva: i-frames de 300 ms (6 ticks). Valor ajustável se o jogo pedir.
- D27 — Tick da sim: 20/s (50 ms por tick). É uma constante única; o servidor, quando existir, pode pedir outro valor.
- D28 — Árvore de habilidades com a essência do PoE2: árvore única compartilhada por todas as classes, quatro tipos de nó (pequenos, de atributo com +5 à escolha, notables e keystones) e atributos com bônus plano por ponto, sem percentual. A diferença para o PoE2 está nos efeitos sobre as habilidades e na quantidade de possibilidades de build.
- D29 — Cura: regeneração base de 0,5% do HP por segundo, reduzida em 50% contra mobs e bosses e em 75% contra players; fora de combate, 10% por segundo a partir de 5 s sem causar nem receber dano, e o adversário reseta (perde o aggro, volta à posição inicial e recupera a vida toda). Poções no estilo dos MMORPGs clássicos: recarga de 3 s, sem limite de estoque total, no máximo 99 por pilha, difíceis de criar ou dropar; as básicas curam vida fixa e as raras e épicas curam porcentagem do HP máximo.
- D30 — Mobs, mapa e valores do boss seguem a sugestão aprovada, em escala ×10 desde o começo; as tabelas e as premissas estão em `docs/pre-alpha.md`. Fórmula de dano: ataque × 1000 ÷ (1000 + defesa), mínimo 1. A âncora dos números do boss (jogador nível 10, HP ~2200, defesa 100, DPS 450) é a meta para os efeitos dos atributos e os status dos itens.
- D31 — Inventário: bolsa de 50 espaços no pré-alpha; a expansão, até o máximo de 999, fica para depois.
- D32 — Classe única no pré-alpha: guerreiro, corpo a corpo, HP inicial 1000. O HP aumenta com itens, árvore de habilidades e relíquias (o slot de relíquia está entre os 12 de equipamento).
- D33 — Skills só com recarga no pré-alpha, sem mana. O sistema de mana entra no futuro.
- D34 — Atributos, árvore e skills aprovados: Força +5 ataque, Vitalidade +20 HP, Destreza +2 de velocidade de ataque e Sabedoria +2 de foco por ponto; árvore de 68 nós com nós pequenos, de atributo, notables e keystones; 6 skills, ultimate e passiva conforme a tabela de `docs/pre-alpha.md`.
- D35 — Itens, inventário e poções aprovados: status base por slot, multiplicador de raridade, pesos de drop, bolsa de 50 espaços, pilhas de 99, poções comum 350 e incomum 500 fixos, raro 30% e épico 50% do HP máximo, sem poções acima de épico.
- D36 — Combate: ataque básico de 100% do ataque a cada 1000 ms, alcance de 1 m, alvo mais próximo no arco de 90°; esquiva de 3 m em 400 ms com i-frames nos primeiros 300 ms; sem crítico, precisão ou bloqueio; o nível não muda status base; respec grátis em qualquer lugar; o boss se chama Colosso.
- D37 — Git: o agente pode fazer `add`, `commit` e `push` na `main`. Qualquer outro comando que mude o repositório continua com o dono.
- D38 — Combate na sim (task 3): alcance do golpe dos mobs = 1000 subunidades, igual ao golpe básico do jogador; golpe em área do Brutamontes = círculo de raio 2500 centrado no próprio mob, com o aviso de 800 ms dentro do intervalo de 2500 ms; as cerca de 20 rochas do mapa são 1 tile bloqueado cada, em posições fixas e sem A* — mobs e jogador deslizam nelas, e um mob pode prender-se se o alvo ficar exatamente atrás de uma rocha. A task está em `docs/tarefas/task-03-combate.md`.

## A confirmar

Nenhuma pendência no momento.
