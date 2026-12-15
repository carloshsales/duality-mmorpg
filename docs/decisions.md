# Decisões
- Godot 4.6.x (versão fixa no README), 2D, vista top-down 3/4, Windows primeiro.
- MVP do cliente sem servidor. A sim é GDScript puro atrás de um adaptador local, trocável por
  rede (servidor TypeScript autoritativo na fase seguinte, quando a sim será portada).
- Fixtures de replay gravadas agora serão o critério de aceite do porte para TypeScript.
- Mundo em tiles (8 direções, A*), tick de 10/s, RNG com semente, só inteiros nas decisões.
- Skills: automático por prioridade + hotkeys de ultimate e buffs. Mobs comuns passivos, elites
  e bosses agressivos. Loot direto ao inventário com auto-venda por grau.
- PvP só em mapas marcados; dungeons privadas por grupo (fase futura).
- Arte provisória por script e pacotes CC0 (licença registrada em assets/LICENSES.md).
- Persistência local é provisória. Segurança, UUIDs e economia: fase do servidor.