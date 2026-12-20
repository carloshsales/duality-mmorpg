# 01 — Spike de visual e desempenho

Objetivo: validar a câmera estilo MIR4 em 3D com arte de formas básicas e medir o desempenho no PC alvo (Ryzen 5 5600G, 12 GB DDR4, gráficos no mínimo, meta 50 a 60 fps). Sem sim, sem rede, sem regras de jogo.

## Conteúdo
- Terreno plano grande com cor sólida e alguns obstáculos (caixas).
- Jogador (cápsula) com movimento por WASD relativo à câmera.
- Câmera em terceira pessoa com rotação livre (arrastar o mouse) e zoom (roda).
- N mobs (cápsulas) espalhados, N configurável: 50, 100 e 300.
- Luz direcional com sombras ligáveis.
- Presets de qualidade: Mínimo (sem sombras, sem MSAA) e Alto (sombras ligadas).
- Overlay com FPS, tempo de frame e draw calls, atualizado a ~10 Hz.

## Fora de escopo
Sim, combate, IA, rede, Blender, arte final, cenário detalhado, animação.

## Critério de aceite do spike
Medido por mim em build exportado no PC alvo, preset Mínimo: 50 a 60 fps com 100 mobs. Registro dos números em docs/spike-resultados.md.