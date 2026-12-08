# Teste de fluidez — 2026-12-08

Executado com `sddm-greeter-qt6 --test-mode`, duas janelas fullscreen em monitores físicos diferentes, ambas em 1920×1080: DP-3 (60 Hz) e HDMI-A-1 (100 Hz). Renderização OpenGL na AMD Radeon RX 580. Cada medição durou 24 segundos, com os primeiros dois segundos descartados para aquecimento. O teste preservou a sessão Hyprland e restaurou suas regras temporárias de posicionamento.

| Medida | DP-3 | HDMI-A-1 |
| --- | --- | --- |
| Mistura procedural, antes | 5,69 fps | 5,81 fps |
| Apresentação otimizada, ciclo completo | 30,00 fps | 30,00 fps |
| Apresentação otimizada, mistura | 30,00 fps | 29,99 fps |
| Intervalo p95, otimizado | 35 ms | 35 ms |
| Maior intervalo, otimizado | 41 ms | 40 ms |
| Intervalos acima de 100 ms, otimizado | 0 | 0 |

A contagem independente de quadros no `QVideoSink` também registrou 30 fps durante mais de três ciclos. O Canvas procedural não executou pinturas nesse caminho. A abertura mantém o desenho original por meio de um recurso H.264 sem áudio, 1440×1080, 30 fps, 6,4 segundos; o tema posiciona a composição 4:3 com margens pretas sem deformá-la.

Dados: [antes](baseline.json) e [depois](video-verified.json). A medição é do greeter real em modo de teste sob XWayland, dentro da sessão existente. Não mede a inicialização a frio nem o servidor gráfico da tela de login do sistema. O MP4 tem cadência de 30 fps, mesmo no monitor de 100 Hz.

Reprodução: `python3 scripts/benchmark_sddm.py --label local --seconds 24`. O script abre telas de teste, ocupa temporariamente os monitores, ignora teclas de avanço durante a medição e restaura a configuração ao terminar. Os logs locais são ignorados pelo Git por conterem dados do ambiente. O teste do fluxo de autenticação e da sincronização fica em `tests/verify_theme.py` e `tests/verify_multimonitor.py`.
