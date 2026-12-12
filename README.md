# MAGI 0.1

Tema para **SDDM com Qt 6**, inspirado nas interfaces NERV / MAGI de Evangelion. Login preto com vermelho escuro (#8B0000), diagramas de diagnóstico em âmbar e recuperação em azul. Geometria angular, tipografia técnica e CRT discreto, com elementos desenhados em QML.

![Login preto com símbolo NERV e campo de senha](docs/images/nerv-login.png)

## Versão 0.1

- Login preto, com emblema NERV vermelho no canto superior esquerdo, controles em vermelho escuro (#8B0000) e formulário mínimo: **PASSWORD**, campo de senha e autenticação por **Enter**, usando a última conta do SDDM (ou a primeira disponível).
- Emblema NERV vetorial, sem o SEELE central, sem cabeçalho decorativo e sem widgets laterais. Controles de sessão e energia preservados no rodapé.
- Scanlines discretas em textura estática, brilho contido no campo em foco e bordas retas, sem filtros pesados.
- Abertura em duas cenas: painel ENERGY OBSERVATIONAL DATA com barras inclinadas que sobem até o limite, passam de verde para vermelho e sustentam o estado crítico antes do corte; depois, contornos de campo que se cruzam e se misturam. Escalas âmbar, fundo preto e composição inspirada na referência. Avança automaticamente para o login ao terminar; uma tecla permite pular a abertura.
- Alerta de autenticação alternando cartões vermelhos de tela inteira: **DANGER** sobre faixa preta, selos **ALERT** brancos e inscrições de perigo em japonês; depois **ERROR** preto enquadrado, inspirado em 0:16–0:18 da referência.
- **5 segundos de bloqueio visual** no alerta; depois é possível tentar novamente. Retorno automático após 9 segundos.
- Hyprland selecionado por padrão quando `hyprland.desktop` estiver disponível; outras sessões podem ser escolhidas pelo seletor.
- Recuperação MAGI durante a autenticação e preparação da sessão, com Chrome e terminal pré-carregados em segundo plano (extra Hyprland).
- Abertura sincronizada entre monitores: o término automático ou uma tecla avança todas as telas; o estado visual da autenticação também é compartilhado.
- Animações decorativas pausadas quando encobertas e alerta carregado apenas quando necessário, com liberação ao fechar.

O **SDDM** autentica o usuário e inicia a sessão. O Projeto Magi personaliza a interface; o tema não altera o nome da conta nem sua senha.

## Galeria atualizada — 12/12/2026

### Abertura

[Prévia da abertura em MP4](docs/images/abertura-fluida.mp4): o painel de energia preenche até o limite e termina vermelho; a segunda cena mantém os campos que se cruzam.

![Painel de energia no estado crítico](docs/images/energia-critica.png)

![Abertura animada](docs/images/abertura-globo-animado.gif)

### Alerta de autenticação

DANGER / ERROR em vermelho e preto, com selos ALERT brancos. Bloqueio inicial de cinco segundos e retorno automático após nove segundos.

![DANGER com ALERT branco](docs/images/alerta-revisado-liberado.png)

![Animação DANGER / ERROR](docs/images/alerta-revisado.gif)

[Imagem do alerta em 4K](docs/images/alerta-revisado-4k.png).

### Invasão e recuperação MAGI

Invasão ramificada da direita para a esquerda. A última célula intacta fica no canto inferior esquerdo, na última fila do CASPER·3; a recuperação azul nasce nela e segue pelos circuitos até os três núcleos. A barra permanece azul em 1% durante a corrupção e sobe rapidamente na recuperação. O estado azul a 100% permanece por 1,3 segundo antes da conclusão; o desktop só é liberado após a prontidão real da sessão.

![Circuitos invadidos](docs/images/magi-invasao.png)

![Última célula intacta no canto inferior esquerdo do CASPER·3](docs/images/casper-ultima-fila.png)

![Invasão e recuperação animadas](docs/images/carregamento-magi.gif)

[Prévia nova: última fila do CASPER e pausa azul, Full HD a 30 fps](docs/images/carregamento-magi-casper-ultima-fila.mp4) · [Imagem em 4K](docs/images/magi-invasao-4k.png) · [Carregador opcional Hyprland](extras/session-loader/README.md).

As prévias são geradas pelo próprio QML, sem credenciais reais. Os GIFs são versões reduzidas; os vídeos MP4 preservam melhor os textos e o movimento.

## Requisitos

- SDDM **0.21+ com greeter Qt 6**.
- Qt Quick, Qt Quick Controls Basic, Qt Quick Window, Qt QML WorkerScript, QtCore e QtMultimedia.
- Fontes DejaVu Sans Mono e Noto CJK no sistema. Share Tech Mono e Saira Condensed estão incluídas.
- Uma sessão instalada, como Hyprland ou GNOME.

Testado no Debian 13, SDDM 0.21 e Qt 6.8. Os testes de interface cobrem 1280×720, 1920×1080 e 3840×2160. O tema não é um tema de GDM.

## Instalação no Debian 13

```bash
git clone https://github.com/Mattaus-1/MAGI-0.1.git
cd MAGI-0.1
bash instalar-magi-debian.sh
```

O script pede `sudo`, cria um backup em `/var/backups/magi.*`, instala as dependências, copia o tema para `/usr/share/sddm/themes/magi` e configura o SDDM para a próxima inicialização. Usa apenas repositórios oficiais do Debian nessa operação, sem modificar permanentemente as fontes APT existentes.

**A sessão atual não é encerrada pelo instalador.** Salve seu trabalho e reinicie para ativar o novo display manager. Se o GDM estava em execução, apenas sair da sessão ainda pode retornar ao GDM até o primeiro reinício.

No canto inferior esquerdo do login, confira a sessão selecionada antes de entrar.

## Atualizar um tema já instalado

```bash
git pull
bash aplicar-tema-seele.sh
```

A atualização cria backup do tema anterior e preserva a sessão em execução. As mudanças serão usadas quando uma nova tela de login for carregada.

## Testar sem encerrar a sessão

```bash
bash scripts/preview.sh
```

Abre o greeter em modo de teste. A autenticação é simulada. Feche as janelas da prévia para voltar ao desktop.

## Outras distribuições

Instale o SDDM com suporte a Qt 6 e os módulos QML equivalentes aos requisitos acima. Copie o conteúdo de `theme/` para `/usr/share/sddm/themes/magi/` e configure:

```ini
# /etc/sddm.conf.d/99-magi.conf
[Theme]
Current=magi
```

A seleção do display manager deve seguir o procedimento da sua distribuição. O instalador automático deste projeto aceita somente Debian 13.

## Personalizar

| Arquivo | O que controla |
| --- | --- |
| `theme/Main.qml` | Cores, formulário, composição e seleção de sessão |
| `theme/components/SplashCard.qml` | Reprodução da abertura, avanço automático e por tecla |
| `theme/components/ProceduralOpening.qml` | Painel de energia e curvas de campo |
| `theme/components/EmergencyOverlay.qml` | DANGER / ERROR, bloqueio de 5000 ms e retorno após 9000 ms |
| `theme/components/SessionRecovery.qml` | Corrupção e onda azul de recuperação |
| `theme/components/InvasionCircuit.js` | Ramificações e rotas dos circuitos |
| `theme/assets/logos/nerv.svg` | Emblema NERV do login |

O carregador opcional de sessão Hyprland está em [extras/session-loader](extras/session-loader/README.md). Ele é separado do SDDM e não é instalado automaticamente.

## Validação e geração das imagens

Com Python 3, PyQt6 Qt Quick, Qt Test, Pillow e FFmpeg disponíveis:

```bash
python3 tests/verify_theme.py
python3 tests/verify_startup.py
python3 tests/verify_energy_opening.py
python3 tests/verify_multimonitor.py
python3 scripts/generate_opening_video.py --asset
python3 scripts/generate_recovery_video.py
python3 scripts/generate_alert_preview.py --gif
```

Os testes verificam seleção de conta e sessão, navegação por teclado, senha vazia, prevenção de autenticação duplicada, falha, bloqueio inicial, recuperação, sucesso e geometria do formulário em três resoluções. Não substituem um login real no display manager.

## Créditos e licença

Baseado no tema [sddm-magi-Evangelion](https://github.com/DesmondZ01/sddm-magi-Evangelion), de **DesmondZ01 / desmonk**, com a personalização Projeto Magi por **Mattaus-1**.

Código sob [licença MIT](LICENSE). Fontes, dados cartográficos e referências visuais têm os créditos e condições descritos em [NOTICE.md](NOTICE.md).

## Sincronização entre monitores

O SDDM usa uma engine QML independente para cada monitor. `GreeterSync.qml` sincroniza eventos da abertura e o estado visual de autenticação por `QtCore.Settings`, em um arquivo temporário no diretório de runtime do greeter. Nenhuma senha ou identificação de conta é gravada nesse canal. Cada sessão real é isolada pelo socket do SDDM; prévias novas ignoram eventos antigos.

A atualização instala `qml6-module-qtcore`, necessário para essa sincronização, antes de copiar o tema. O teste `tests/verify_multimonitor.py` reproduz duas engines independentes e verifica avanço conjunto, autenticação visual e isolamento da senha.

## Fluidez da abertura

A abertura usa a mesma animação das ondas, pré-renderizada em 1440×1080 a 30 fps, sem áudio. O vídeo executa um ciclo de 6,4 segundos e avança automaticamente para o formulário de login nos dois monitores; uma tecla permite pular a abertura; seu decodificador é liberado ao entrar no login. O campo de senha, a seleção de sessão e a autenticação continuam interativos. Os instaladores incluem `qml6-module-qtmultimedia`; se o vídeo não puder ser carregado, o tema usa o renderizador procedural original.

O [relatório de desempenho](docs/performance/README.md) registra o teste do greeter real nos dois monitores. Para regenerar o recurso, use `python3 scripts/generate_opening_video.py --asset` com PyQt6 e FFmpeg. Para verificar imagem, conclusão automática e liberação do vídeo, use `python3 tests/verify_video_opening.py --display` com o módulo QtMultimedia instalado e uma sessão gráfica ativa.
