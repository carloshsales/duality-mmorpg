# Handoff — DM-15 (D2 Spike: mobs, presets de qualidade e overlay)

Feito: 5 arquivos permitidos em client-godot/spike/ (mob_spawner.gd, quality_presets.gd, perf_overlay.gd, spike.tscn, spike.gd). Sem teste novo (a task nao lista client-godot/tests/ como permitido).
mob_spawner.gd: N capsulas (CapsuleMesh, malha e material compartilhados) em grade deterministica; 50/100/300; tecla N cicla 50 -> 100 -> 300 -> 50; sem IA e sem combate.
quality_presets.gd: Minimo desliga sombra e MSAA (Viewport.MSAA_DISABLED); Alto liga sombra e MSAA 4x; inicia no Minimo (D09).
perf_overlay.gd: CanvasLayer com FPS, tempo de frame (ms), draw calls e preset ativo, atualizado a 0.1 s (10 Hz); FPS medido com contagem propria de frames.
spike.gd/spike.tscn: ligam os 3 nos novos; tecla P alterna o preset; N cicla os mobs.
Verificado: GODOT_BIN=/mnt/c/godot/Godot_v4.8-stable_win64_console.exe bash tools/test.sh => "6 passou 0 falhou" exit 0 (suite do DM-14 sem regressao); cena abre em janela real sem erro nem warning.
Runtime validado com scripts temporarios (removidos): ciclo 50->100->300->50 conferido; Minimo sombra=false/msaa=0, Alto sombra=true/msaa=2; overlay a 9.7 Hz; teclas N e P ok; render real: draw calls 33 (100 mobs, Minimo) e 224 (300 mobs, Alto) a 60 fps.

PASSOS [MANUAL] DO DONO, NESTA ORDEM (criterios 4 e 5):
1. Exportar o build do spike: no Godot, "Exportar projeto" e incluir a cena res://spike/spike.tscn como cena principal (project.godot ainda aponta para res://view/main.tscn, que nao existe).
2. Rodar o build exportado no PC alvo (Ryzen 5 5600G, 12 GB DDR4, graficos no minimo) e anotar FPS, tempo de frame e draw calls do overlay em: 50, 100 e 300 mobs, no preset Minimo.
3. Repetir a mesma medicao no preset Alto (tecla P alterna Minimo <-> Alto; tecla N cicla 50 -> 100 -> 300 mobs).
4. Anotar os numeros em docs/spike-resultados.md (arquivo ainda nao existe: criar) e comparar com a meta de 50 a 60 fps com 100 mobs no preset Minimo (specs/01-spike-visual.md).
5. Marcar os criterios 4 e 5 em backlog/tasks/dm-15 - D2-Spike-mobs-presets-de-qualidade-e-overlay.md e passar a task para Done.

Nao usei git nem instalei nada.
Commit sugerido:
feat(view): spike com mobs, presets de qualidade e overlay de desempenho (DM-15)
