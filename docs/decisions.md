# decisions.md — Duality

Arquivo só de acrescentar. Nunca editar entradas antigas: para mudar uma decisão, acrescentar uma entrada nova que a substitui e citar o número da antiga.
Consolidado em 2026-12-18 após o reinício do projeto. Código anterior na tag git pre-reinicio-2026-12.

## Visão e escopo
D01. Jogo: MMORPG de ação 3D estilizado, só desktop (Windows), leve para PCs fracos. Referência de visão e sistemas de poder: MIR4, remodelado visual, conceitual e funcionalmente (sem cópia de assets, nomes ou IP).
D02. Sem Web3. RMT só em futuro distante, com parecer jurídico antes.
D03. Mundo fictício clássico de MMORPG, sem religião real nem temas que possam ofender.
D04. Pilares: poder visível; servidor decide o próprio destino; combate de habilidade; builds de verdade; muitos caminhos de poder; classes por descoberta.
D05. Alpha (sem prazo): 1 mapa principal, 1 servidor, 10 a 20 testadores (amigos), 1 a 2 classes (corpo a corpo e à distância), 1 boss relevante, itens de raridades diferentes, nível máximo 50, pontos de atributo (força, constituição, destreza e outros), progressão acelerada. Critério principal: combate funcional e divertido.
D06. Idioma: português do Brasil. Classificação pretendida: 18+.

## Plataforma, visual e desempenho
D07. Godot 4.8 estável fixado (GDScript). Renderer Compatibility. Só atualizar para 4.8.1 uma vez, antes de começar o marco, e depois não atualizar durante o marco.
D08. Câmera em terceira pessoa com rotação livre, como a do MIR4. Estilo estilizado, não realista. Validar no spike (specs/01-spike-visual.md) antes de investir em regras de jogo.
D09. PC alvo mínimo: AMD Ryzen 5 5600G (gráficos integrados), 12 GB DDR4, gráficos no mínimo, 50 a 60 fps. Preset Mínimo sem sombras e sem MSAA. Meta de entidades: 100 e depois 300. Medir sempre em build exportado, nunca no editor. Teste visual e de desempenho é do dono.
D10. Arte provisória: formas básicas do Godot por código (cor sólida por papel, sem textura). Blender via MCP só em task com o rótulo "blender": só primitivas, sem rig nem animação, no máximo 3 modelos por task, 1 captura por modelo, exportação em .glb. Nunca geradores externos nem assets baixados. Arte final feita por agente sob instruções do dono (sujeita a avaliação de direitos).
D11. OpenCode v2.2.0. Servidores MCP ficam em mcp.servers (formato V2, campo disabled em vez de enabled). Tokens e segredos nunca ficam no repositório.

## Arquitetura e simulação
D12. Cliente Godot fino. Servidor autoritativo como última fase (Node/WebSocket/PostgreSQL ou Rust: a linguagem é decidida no marco do servidor). O servidor valida tudo; o cliente só envia comandos e desenha eventos e estado.
D13. Fase atual: cliente sem servidor. Simulação em GDScript puro em client-godot/sim/ (sem Node, SceneTree, Input, Time, randi, randf nem float em decisões; só inteiros) atrás de um adaptador (LocalServer hoje, rede depois) com send_command(cmd) e o sinal events(batch). Dependência: view -> adapters -> sim, nunca o contrário.
D14. Comandos e eventos: Dictionaries JSON-compatíveis com "type" e "tick". Tick de 10/s (PvP: 20/s) como constante única; durações nos dados em milissegundos, convertidas em ticks. RNG mulberry32 com semente. Entidades por ordem de id. Nunca iterar Dictionary para decidir.
D15. Fixtures de replay (log de comandos e eventos esperados) são o critério de aceite do futuro porte da sim. Refatorações exigem teste golden.
D16. Movimento livre (substitui a lógica em grade). A grade serve só de terreno e navegação.
D17. A sim é um plano 2D (x, y) sem eixo z. Relevo e verticalidade são só da view.
D18. A política do automático roda na sim/servidor (o cliente só envia a configuração), para o servidor distinguir automático de manual e aplicar o rendimento menor.
D19. Segurança futura: itens com identidade têm UUID ordenável; operações em transação com atualização condicional, idempotência e registro append-only de eventos; ouro e materiais como quantidades com ledger; limites de comandos; detecção por comportamento; no máximo 2 sessões ativas por pessoa. O cliente nunca é confiável. Persistência local é provisória.
D20. Stats por camada única de modificadores (flat, increased, more). Itens, árvore, skills, codex, pets e relíquias emitem modificadores no mesmo formato. O formato aceita desde já os campos opcionais scope (por skill, tag ou PvP) e duration (modificadores temporários).

## Combate e builds
D21. Combate de ação: movimento livre, ataque no alvo, esquiva, skills e ultimate são do jogador. Sem jogo offline.
D22. Cada personagem tem 1 passiva, 6 skills e 1 ultimate. Kit do guerreiro: passiva Berserk; Estocada; Avanço; Giro de Espada; Destruição; Ultimate (conforme o contexto inicial do projeto).
D23. Esquiva: recarga de 10 s, sem custo de recurso, com frames de invulnerabilidade (definidos em milissegundos e convertidos em ticks, com tolerância de latência).
D24. Árvore de habilidades igual para todos os personagens (estilo PoE2). Cada galho dá um tipo de status básico. Ela é o sistema de pontos de status. Respec grátis no alpha; troca de classe permitida com reset de pontos.
D25. Automático: recurso opcional de farm e XP, rende menos que o manual, desliga após N mortes seguidas. Em boss pode usar rotação aleatória de skills. Não existe no PvP (100% manual).
D26. Mobs comuns passivos até serem atacados; elites e bosses agressivos (aggro, perseguição, leash, respawn). Densidade vem dos dados do mapa.
D27. Loot vai direto ao inventário (exceção: baús de worldboss). Filtro de auto-venda por grau, padrão conservador. Morte em PvE: volta ao último spawn, sem penalidade.

## Classes e progressão
D28. Classes iniciais e outras por raridade (comum, rara, épica, lendária, secreta), obtidas jogando, em missões e mistérios. Alpha: corpo a corpo e à distância.
D29. Nível máximo: 50 no alpha e no beta, 100 no lançamento (em dados; pode mudar com atualizações).
D30. Codex por conta, com tiers bronze, prata, ouro, platina e diamante por espécie e dificuldade maior; bônus iniciais pequenos; teto global de bônus.
D31. Primeiro sistema de poder depois do combate: pets, relíquias e outros itens passivos. Sistemas de poder são fontes de modificadores, especificados um a um por ficha, depois do loop base (combate, loot, inventário, persistência).

## Mundo, facções e PvP
D32. Estrutura: mapa principal -> mapas secundários. Alpha: 1 mapa principal. Lançamento: 3.
D33. Dungeons: PvE aleatórias no mapa; PvP e solo por invocação, com chaves dropadas por mini bosses e bosses. PvE em instância privada por grupo; PvP compartilhada.
D34. Facções: luz e escuridão (divindades fictícias). Escolha obrigatória ao concluir a missão principal do nível 20 (configurável em dados); não existe jogador neutro depois. Antes disso faction = 0 e não entra em mapas PvP. A facção é só uma tag, sem bônus de gameplay.
D35. Cada guilda pertence a uma facção; só membros dessa facção entram. Alianças podem cruzar facções e só têm efeito no FullPVP.
D36. Troca de facção: item-chave criado com 5 fragmentos dropados em worldbosses; custo: debuff de 20% em todos os status, só em PvP, por 5 dias.
D37. Modos de PvP por mapa: none, faction (só facção x facção) e full (todos, exceto mesma guilda ou mesma aliança). Cada mapa tem pvp_base; eventos (worldboss vivo, castelo vulnerável) só elevam o modo efetivo.
D38. Hostilidade, em ordem: mesma entidade; modo none; facção 0 (nunca hostil); modo full (não hostil se mesma guilda ou mesma aliança, senão hostil); modo faction (hostil se facções diferentes). Função única na sim/servidor; o cliente só pinta o nome (vermelho para inimigos). Mobs e guardiões são hostis a todos os jogadores.
D39. Morte em PvP fora de arena: perda leve de XP e gold, recuperáveis por vias distintas. Em arena: nenhuma penalidade.
D40. Worldbosses: cada mapa principal tem 3, com no máximo 1 ativo por ciclo (horário a definir). Enquanto vivo, o mapa vira FaccaoPVP. O boss dropa baús no chão de várias raridades (abre disputa entre jogadores). O PvP termina quando todos os baús forem coletados. O agendamento é externo à sim (comando do servidor); a escolha do boss usa o RNG com semente.
D41. Castelos: um por cidade principal. A guilda dona o mantém por X tempo; depois fica vulnerável e QUALQUER guilda (inclusive da mesma facção) pode tomá-lo destruindo o guardião. Durante o cerco o modo é full. O dono recebe imposto sobre gold gasto em NPCs e itens criados por NPC, e uma tag especial aparece acima do nome. Os tempos são externos à sim.

## Economia, contas e operação
D42. Quase tudo custa moeda, em especial tudo ligado a poder. Itens negociáveis (leilão e troca direta). Crafting e melhoria de equipamento com status adicionais.
D43. Máximo de 2 contas por pessoa, abertas simultaneamente no mesmo PC. Estratégia contra bots a definir.
D44. Moderação: filtragem por IA com avisos de recorrência e equipe inicial de 2 ou 3 pessoas para análise e penalidades. Sem chat no alpha (chat na 1.0 ou antes, conforme a comunidade).
D45. Hospedagem: tentar rodar no PC do dono antes do alpha; se não der, servidor alugado (ex.: AWS) em região próxima aos testadores.
D46. Monetização futura: passes com visuais e recursos básicos de conveniência (slots, perfis de automação, bônus pequenos), sem tempo offline. Poder vendável só depois do RMT. Cuidado com loot box, menores e LGPD; parecer jurídico antes.

## Processo
D47. Specs curtas e tasks pequenas (até ~5 arquivos), planejadas em ondas. Uma task por sessão do agente. AGENTS.md curto e estável.
D48. Git (add, commit, push, reset), npm e instalações: só o dono, quando o agente pedir no handoff. O agente roda só tools/test.sh e lê arquivos.
D49. Modelo forte só para planejar e revisar; barato para implementar. Registrar por task: modelo, consumo, iterações e se passou de primeira. Critérios [MANUAL] são só do dono. Task com critério desmarcado não pode ficar Done. Arquivar tasks do marco com backlog cleanup depois da tag git.

## A confirmar
- D17 (sim em plano 2D) e D18 (automático na sim/servidor): recomendações minhas, ainda não confirmadas.
- Se "recursos em cash" para alcançar jogadores antigos é moeda do jogo ou dinheiro real (conflita com D46 se for dinheiro real).
- Fragmentos de troca de facção vinculados à conta (recomendado) ou negociáveis.
- Reset do servidor: recomendação inicial de servidor persistente com ranking sazonal.

## Pendências
Regra de conquista do castelo (crédito do dano ao guardião); X tempo do castelo e janela de cerco; % do imposto; jogador sem guilda no cerco; limite de guildas por aliança e congelamento de alianças no cerco; aviso e proteção pós-morte do worldboss; tempo máximo de vida do worldboss; zonas seguras; horário e ciclo dos worldbosses; regras de coleta dos baús; i-frames da esquiva em ms; rendimento do automático (% do manual); fórmula de dano e sangramento; estratégia contra bots; plano para atrair os primeiros jogadores; conjunto final de classes; quem produz a arte final; direitos sobre material gerado por IA; classificação etária e LGPD (parecer jurídico).

## Histórico (substituído)
- "Vista top-down 3/4 estilo Tibia, lógica em grade com visual interpolado": substituída por D08 e D16.
- "Android depois": substituída por D01 (só desktop).
- "Uma entidade por tile": removida junto com a lógica em grade.
- "2D com Godot (não 3D)": reaberta e substituída por D08, sujeita à validação do spike.
- "Sessão única": ajustada por D19 e D43 (até 2 sessões por pessoa).

## Spike de visual (DM-15)
D50. Presets de qualidade do spike: Minimo = sem sombra e sem MSAA; Alto = sombra ligada e MSAA 4x. O MSAA é aplicado no Viewport 3D (`Viewport.msaa_3d`) e a sombra na `DirectionalLight3D.shadow_enabled`. O preset inicial é Minimo, porque é o alvo do spike (D09).
D51. Overlay de desempenho do spike: mostra FPS, tempo de frame (ms), draw calls e o preset ativo, atualizando a ~10 Hz. O FPS é medido com contagem própria de frames, porque `Performance.TIME_FPS` só atualiza uma vez por segundo. O tempo de frame vem de `Performance.TIME_PROCESS` e os draw calls de `Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME` (que valem 0 em modo headless).
D52. Carga do spike: os mobs são cápsulas com malha e material compartilhados, espalhados em grade determinística (sem RNG) para a mesma quantidade renderizar sempre a mesma cena. A quantidade é cíclica por tecla (50 → 100 → 300) e o preset alterna por tecla. Isso é arte provisória do spike (D10), não regra de jogo: sem IA, sem combate e sem rede.