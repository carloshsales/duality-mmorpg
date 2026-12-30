# Duality — pré-alpha

Documento operativo, 27/12/2026, revisado em 29/12/2026. Este arquivo define o escopo. `docs/visao.md` é referência de longo prazo e não é escopo. `docs/decisoes.md` registra o porquê.

## Objetivo

Provar **progressão e poder** em jogo local: nível, atributos, skills e equipamento deixam o personagem visivelmente mais forte, e o combate sustenta esse poder.

Não é objetivo agora: multiplayer, servidor, PvP, economia, retenção de jogadores.

## Formato

- Cliente Godot 4.8 estável, renderer Compatibility, Windows, desktop.
- Um jogador, local, sem rede e sem servidor.
- Sem save: cada sessão começa do zero. Save entra quando o dono pedir, para testes.
- Nada além da Godot Engine: sem addons, sem Blender, sem geradores ou assets externos.
- Arte provisória: formas básicas (BoxMesh, CapsuleMesh, CylinderMesh, SphereMesh) com cor sólida por papel.
- Código em inglês; documentação e conversa em pt-BR.

## Escopo

1. Personagem: classe única, guerreiro de corpo a corpo, com HP inicial 1000; câmera em terceira pessoa com rotação livre; movimento WASD.
2. Combate: ataque básico, 6 skills, 1 ultimate, 1 passiva, todas só com recarga (sem mana no pré-alpha), esquiva sem recurso com 10 s de recarga e i-frames (ver seções Combate e Skills).
3. Inimigos: 3 tipos de mob (passivo ou agressivo, com aggro, leash e respawn) e 1 boss, o Colosso, com três fases por vida (ver seções Mobs e mapa e Boss).
4. Progressão: XP, nível sem teto definido, 1 ponto de árvore por nível, 4 atributos básicos, respec grátis. O nível não muda status base.
5. Árvore de habilidades única, com 4 galhos, no formato do PoE2 (ver seção Árvore de habilidades).
6. Itens: 7 raridades, 12 slots de equipamento, inventário de 50 espaços, drop de mobs e do boss (ver seções Itens e Inventário).
7. Automático: política na sim, sem redução de dano, de XP nem de drops; desliga após 3 mortes, rotação aleatória no boss. Não esquiva e não corre: fica no local e só se move até 3000 subunidades (3 tiles) para alcançar o alvo; ataca apenas mobs e sempre o mais próximo. Cada skill tem uma chave de uso no automático: ligadas são usadas no modo automático, desligadas só manualmente. A ultimate nunca é usada no automático. O ataque básico é usado sempre, mesmo com todas as skills desligadas. É um conforto para o jogador, não uma punição: rende menos só porque a política é mais simples que o jogador.
8. Morte PvE: volta ao spawn, sem penalidade.
9. Cura: regeneração reduzida em combate, poções de cura com recarga de 3 s em vários níveis, regeneração rápida fora de combate com reset de luta (ver seção Cura).

## Fora do escopo

Facções, PvP, worldboss, castelos, guildas, economia (leilão, troca), crafting, melhoria, codex, pets, sistema de relíquias, segunda classe, projéteis, save, servidor, rede, Hamachi, monetização, arte final, otimização gráfica.

## Números (ajustáveis em dados)

| Item | Valor |
| --- | --- |
| Tick da sim | 20/s |
| Esquiva | recarga 10 s; rola 3 m em 400 ms; i-frames nos primeiros 300 ms |
| Automático | mesmo dano, XP e drops do manual; desliga após 3 mortes; não esquiva nem corre; move-se até 3000 subunidades (3 tiles) |
| Pontos de árvore | 1 por nível |
| Raridades | comum, incomum, raro, épico, lendário, mítico, angelical |
| Slots (12) | arma, arma secundária, capacete, peito, luva, bota, colar, anéis, braceletes, brincos, amuleto, relíquia |
| Boss | 3 fases: 100%, 60% e 25% do HP (ver seção Boss) |
| Mapa | 1 mapa, 3 tipos de mob, 1 boss |
| Regeneração | base 0,5% do HP/s; em combate contra mobs e bosses, 50% da base; fora de combate, 10% do HP/s |
| Poções | recarga de 3 s; comum 350 e incomum 500, fixos; raro 30% e épico 50% do HP máximo; sem limite de estoque, máximo 99 por pilha |
| Inventário | 50 espaços; expansão futura até 999 |

## Combate

- Ataque básico: 100% do ataque a cada 1000 ms, alcance de 1 m, alvo = inimigo mais próximo no arco de 90° à frente.
- Esquiva: rola 3 m em 400 ms, na direção do movimento (ou para onde o personagem olha, se estiver parado); i-frames nos primeiros 300 ms; recarga de 10 s; sem recurso; durante o rolamento não ataca.
- Sem crítico, sem precisão e sem bloqueio.

## Skills

Todas só com recarga, sem mana no pré-alpha. O dano é porcentagem do ataque.

| Skill | Galho | Efeito | Recarga |
| --- | --- | --- | --- |
| Golpe Carregado | Força | 200% do ataque em um alvo | 4 s |
| Giro | Força | 100% do ataque em todos num raio de 2,5 m | 6 s |
| Estocada | Destreza | avança 3 m e causa 120% do ataque | 5 s |
| Rajada | Destreza | 3 golpes de 50% do ataque em 0,6 s | 8 s |
| Guarda | Vitalidade | −60% do dano recebido por 2 s | 12 s |
| Grito de Guerra | Sabedoria | inimigos num raio de 6 m recebem +25% de dano por 5 s | 15 s |
| Tempestade de Aço (ultimate) | centro | 8 golpes de 150% do ataque em todos num raio de 4 m, em 2 s | 60 s |
| Veterano (passiva) | centro | +100 de HP e +5% de XP | — |

## Árvore de habilidades

A essência é a do PoE2:

- uma árvore única, compartilhada por todas as classes; cada classe começa em um ponto diferente (no pré-alpha há uma classe só, então todos começam no mesmo ponto);
- quatro tipos de nó: pequenos (bônus menor), nós de atributo (+5 a um atributo à escolha), notables (bônus maior e nomeado, no fim de um cluster) e keystones (mudam a build, com troca);
- os atributos dão bônus plano por ponto, sem percentual.

A diferença para o PoE2 está nos efeitos sobre as habilidades e na quantidade de possibilidades de build, menor aqui.

**Atributos**

| Atributo | Efeito por ponto |
| --- | --- |
| Força | +5 de ataque |
| Vitalidade | +20 de HP máximo |
| Destreza | +2 de velocidade de ataque (base 100; intervalo do golpe = 1000 ms × 100 ÷ VA) |
| Sabedoria | +2 de foco (base 100; recarga = base × 100 ÷ foco) |

**Tamanho e desenho:** 68 nós. Cada galho tem 6 nós de atributo em linha; no 2º e no 4º nó sai um cluster de 3 nós pequenos e 1 notable; no fim fica o keystone; as skills do galho ficam nos nós 3 e 5. O centro tem a passiva, que já começa ativa, e a ultimate, que abre com 8 pontos gastos. Cada nível dá 1 ponto de árvore, e o respec é grátis, em qualquer lugar.

**Nós pequenos:** +10 ataque (Força), +50 HP (Vitalidade), +5 VA (Destreza), +5 foco (Sabedoria).

| Galho | Notables | Keystone, com troca |
| --- | --- | --- |
| Força | Lâmina Afiada: +25 ataque. Impacto: +20% de dano do golpe básico | Fúria: +30% de ataque, −20% de defesa |
| Vitalidade | Pele de Ferro: +150 defesa. Sangue Quente: +50% de regeneração de HP | Último Fôlego: abaixo de 25% de HP, recupera 30% do HP (recarga 60 s); −10% de velocidade de movimento |
| Destreza | Mãos Leves: +15 VA. Passo Leve: +10% de velocidade de movimento | Reflexos: esquiva recarrega 30% mais rápido; −10% de HP máximo |
| Sabedoria | Mente Clara: +20 foco. Olhar Frio: +10% de dano das skills | Foco Absoluto: ultimate recarrega 40% mais rápido; −10% de VA |

## Itens

**Status base na raridade comum:**

| Slot | Status |
| --- | --- |
| Arma | +60 ataque |
| Arma secundária | +30 ataque, +20 defesa |
| Capacete | +20 defesa, +60 HP |
| Peito | +50 defesa, +100 HP |
| Luva | +20 ataque, +20 defesa |
| Bota | +20 defesa, +10% de velocidade de movimento |
| Colar | +100 HP |
| Anéis | +30 ataque |
| Braceletes | +40 defesa |
| Brincos | +80 HP |
| Amuleto | +60 HP, +30 defesa |
| Relíquia | +50 HP, +10 ataque |

**Multiplicador de raridade** (aplica a todos os status do item): comum 1,0; incomum 1,3; raro 1,7; épico 2,2; lendário 2,8; mítico 3,5; angelical 4,5.

**Drops** (o slot é sorteado entre os 12):

| Fonte | Chance | Pesos de raridade |
| --- | --- | --- |
| Limo | 25% de 1 item | comum 60, incomum 30, raro 9, épico 1 |
| Lobo | 30% de 1 item | comum 50, incomum 33, raro 14, épico 2,8, lendário 0,2 |
| Brutamontes | 60% de 1 item | comum 25, incomum 35, raro 30, épico 8,5, lendário 1,3, mítico 0,2 |
| Colosso | 4 itens | incomum 30, raro 40, épico 22, lendário 7, mítico 0,9, angelical 0,1 |

**Poder** (número do painel): ataque + defesa + HP ÷ 10 + VA + foco.

## Inventário

- Bolsa com 50 espaços iniciais. A expansão, até o máximo de 999, fica para depois do pré-alpha.
- Poções e consumíveis empilham até 99 por espaço; equipamentos ocupam um espaço cada.
- Os itens dropados vão direto para a bolsa. Com a bolsa cheia, o item não entra e aparece um aviso.
- Uma tela simples de inventário: ver, equipar nos 12 slots, usar poção e descartar.

## Cura

- Regeneração base: 0,5% do HP máximo por segundo.
- Em combate contra mobs e bosses: 50% da base. Contra players: 25% da base; não há PvP no pré-alpha, a regra fica registrada para depois.
- Fora de combate: 10% do HP máximo por segundo, a partir de 5 s sem causar nem receber dano. O adversário perde o aggro, volta à posição inicial e recupera a vida toda, então dá para resetar uma luta.
- Poções de cura, no estilo dos MMORPGs clássicos: recarga de 3 s; sem limite de estoque total, com no máximo 99 por pilha; são difíceis de criar ou dropar, então a escassez é o limite. No pré-alpha só dropam (a criação fica para depois, com o crafting). Comum cura 350 fixo e incomum 500 fixo; raro cura 30% do HP máximo e épico 50%. Não há poções acima de épico no pré-alpha. Drop: 4% por mob; o Colosso sempre dropa 3 (comum 60, incomum 30, raro 9, épico 1).

## Mobs e mapa

Premissas: 1 tile = 1000 subunidades = 1 m. Jogador nível 1: HP 1000, ataque 100, defesa 0, golpe básico a cada 1000 ms, alcance 1000, velocidade 5000 subunidades/s. Dano = ataque × 1000 ÷ (1000 + defesa), mínimo 1.

| Mob | Papel | HP | Dano | Intervalo | Alcance | Velocidade | Aggro | Leash | Respawn | XP |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Limo | passivo; só revide | 300 | 50 | 1500 ms | 1000 | 3000 | — | — | 8000 ms | 100 |
| Lobo | agressivo e rápido | 450 | 90 | 1200 ms | 1000 | 5500 | 2000 | 4000 | 12000 ms | 180 |
| Brutamontes | lento; golpe em área de raio 2,5 m no próprio mob, com aviso de 800 ms dentro do intervalo | 1400 | 220 | 2500 ms | 1000 | 3000 | 1500 | 3000 | 20000 ms | 500 |

Mapa de 100 × 100 tiles (100 m × 100 m): spawn no centro da borda sul; limos nos 30 m do sul (8 grupos de 3); lobos na faixa do meio (6 grupos de 3); brutamontes nos 25 m do norte (4 grupos de 2); arena do Colosso no extremo norte, círculo de raio 15 m, com entrada por um corredor de 5 m; cerca de 20 rochas de 1 tile como obstáculo, em posições fixas. XP por nível = 1000 × nível.

## Boss

O Colosso, com três fases por vida:

- **100% de vida:** ataques simples e uma skill em linha reta que causa dano.
- **60% de vida:** a skill em linha reta continua, e entra uma skill em área pequena, de rotação simples.
- **25% de vida:** o dano aumenta e a defesa aumenta um pouco. Entra a skill que cobre a arena inteira, com pontos seguros para onde o jogador deve se mover. Essa skill causa bastante dano e é ativada apenas ao chegar a 25% de vida, e de novo ao chegar a 5%.

| Item | Valor |
| --- | --- |
| HP | 30000 |
| Defesa | 200; na fase 3, 300 |
| Velocidade | 3500 subunidades/s |
| Ataque simples | 100 de dano, intervalo 2500 ms, alcance 1500, aviso de 600 ms |
| Skill A, linha reta (fase 1+) | 300 de dano; faixa de 12 m × 1 m; aviso 1000 ms; recarga 7 s |
| Skill B, área pequena (fase 2+) | 220 de dano; círculo de raio 2,5 m; aviso 1200 ms; recarga 9 s |
| Fase 3, aos 25% | dano ×1,5; defesa +50% |
| Skill C, arena inteira (aos 25% e aos 5%) | 1000 de dano (1500 na fase 3); aviso 3000 ms; 4 pontos seguros de raio 2 m, em posições sorteadas; dano aplicado ao longo de 1500 ms |

Âncora dos números: jogador nível 10 com 3 ou 4 peças comuns/incomuns, HP ~2200, defesa 100, DPS 450. Essa é a meta para os efeitos dos atributos e os status dos itens; se ela mudar, o boss é retunado. O dano da skill C é aplicado ao longo de 1500 ms para que os 300 ms de i-frames não a anulem.

## Arquitetura

- Sim em GDScript puro em `client-godot/sim/`:
  - sem Node, SceneTree, Input, Time, randi, randf;
  - sem float em decisões; só int;
  - RNG com semente; entidades por ordem de id; nunca iterar Dictionary para decidir;
  - divisão e módulo de negativos só por `imath`;
  - durações em ms nos dados, convertidas em ticks.
- Posição em subunidades inteiras (1 tile = 1000), movimento livre, sem regra de uma entidade por tile. A sim vive em plano 2D; altura e relevo só na view.
- Comandos e eventos são Dictionaries com `type` e `tick`.
- Modificadores de poder: `flat`, `increased`, `more`, com `scope` opcional (skill ou tag) e `duration`.
- Adaptador entre view e sim: `send_command(cmd)` e sinal `events(batch)`. Hoje, `LocalServer`.
- Dependência: view → adapters → sim.
- Comandos de debug na sim (dar XP, dar item, matar, mudar nível) para testar progressão sem save.

## Ordem de construção

1. Base: projeto Godot, runner de teste headless (`tools/test.sh`), câmera e movimento.
2. Sim: grade, RNG, `imath`, mundo, movimento, tick.
3. Combate: ataque, dano, mobs, esquiva.
4. Progressão: XP, nível, atributos, respec.
5. Árvore de habilidades: 4 galhos, 6 skills, ultimate e passiva.
6. Itens: raridades, slots, drops.
7. Boss.
8. Automático.
9. Painel de poder na UI e ajuste da curva.

## Decisões em aberto

Nenhuma no momento. Novas dúvidas entram em `docs/decisoes.md`, seção "A confirmar".
