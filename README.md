# MAGI 0.1

Tema para **SDDM com Qt 6**, inspirado nos terminais MAGI / SEELE de Evangelion. Estética Evangelion Amber CRT: preto absoluto, âmbar fosfórico (#FF9900), laranja intenso (#FF6600), tons secundários (#CC7700) e elementos desenhados diretamente em QML.

![Login Amber CRT com SEELE e campo de senha](docs/images/seele-login.png)

## Versão 0.1

- Login sem widgets laterais, com símbolo SEELE no centro e formulário mínimo: **PASSWORD**, campo de senha e autenticação por **Enter**, usando a última conta do SDDM (ou a primeira disponível).
- Emblema SEELE com contornos nítidos em resolução nativa, brilho contido, movimento lento das pupilas e glitch analógico intermitente em âmbar.
- Scanlines discretas em textura estática, brilho contido no campo em foco e bordas retas, sem filtros pesados.
- Abertura em proporção 4:3 com traçados psicográficos irregulares, nomes verticais de canais e contornos de campo, inspirada nos segundos 0:09–0:10 da referência; avança somente ao pressionar uma tecla.
- Alerta de autenticação com **ERROR ampliado**, ícones vetoriais **DANGER**, faixa de advertência em movimento, os três sistemas MAGI em rejeição e módulos de erro em cascata.
- **5 segundos de bloqueio visual** no alerta; depois é possível tentar novamente. Retorno automático após 9 segundos.
- Hyprland selecionado por padrão quando `hyprland.desktop` estiver disponível; outras sessões podem ser escolhidas pelo seletor.
- Recuperação MAGI durante a autenticação e preparação da sessão, com Chrome e terminal pré-carregados em segundo plano (extra Hyprland).
- Abertura sincronizada entre monitores: uma única tecla avança todas as telas; o estado visual da autenticação também é compartilhado.
- Animações decorativas pausadas quando encobertas e alerta carregado apenas quando necessário, com liberação ao fechar.

O **SDDM** autentica o usuário e inicia a sessão. O Projeto Magi personaliza a interface; o tema não altera o nome da conta nem sua senha.

## Galeria

![Prévia aproximada: pupilas e glitch do SEELE em velocidade real](docs/images/seele-olhos-animados.gif)

### Abertura

[Ver a prévia fluida em MP4](docs/images/abertura-fluida.mp4).

![Abertura com traçados psicográficos](docs/images/seele-abertura.png)

![Traçados e campo magnético animados](docs/images/abertura-globo-animado.gif)

### Alerta de autenticação

![Alerta com bloqueio inicial de 5 segundos](docs/images/alerta-revisado-bloqueado.png)

![Animação do alerta, bloqueio e liberação para nova tentativa](docs/images/alerta-revisado.gif)

[Ver o alerta em 4K](docs/images/alerta-revisado-4k.png).

As capturas foram geradas em modo de teste, sem credenciais reais. O GIF é uma prévia reduzida; o tema renderiza os elementos na resolução da tela.

## Requisitos

- SDDM **0.21+ com greeter Qt 6**.
- Qt Quick, Qt Quick Controls Basic, Qt Quick Window e Qt QML WorkerScript.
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
| `theme/components/SplashCard.qml` | Abertura, globo de caracteres e avanço por tecla |
| `theme/components/EmergencyOverlay.qml` | Alerta, `lockDuration` de 5000 ms e `displayDuration` de 9000 ms |
| `theme/components/BlackArchCode.qml` | Atualização e aparência dos caracteres do BlackArch |
| `theme/components/WorldGlobe.qml` | Globo terrestre, grade e velocidade de rotação |
| `theme/components/SeeleEmblem.qml` | Emblema SEELE |

O carregador opcional de sessão Hyprland está em [extras/session-loader](extras/session-loader/README.md). Ele é separado do SDDM e não é instalado automaticamente.

## Validação e geração das imagens

Com Python 3, PyQt6 Qt Quick, Qt Test e Pillow disponíveis:

```bash
python3 tests/verify_theme.py
python3 scripts/generate_previews.py --abertura-gif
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

A abertura usa a mesma animação das ondas, pré-renderizada em 1440×1080 a 30 fps, sem áudio. O vídeo repete até uma tecla avançar os dois monitores; seu decodificador é liberado ao entrar no login. Olhos, glitch e autenticação continuam interativos. Os instaladores incluem `qml6-module-qtmultimedia`; se o vídeo não puder ser carregado, o tema usa o renderizador procedural original.

O [relatório de desempenho](docs/performance/README.md) registra o teste do greeter real nos dois monitores. Para regenerar o recurso, use `python3 scripts/generate_opening_video.py --asset` com PyQt6 e FFmpeg. Para verificar imagem, repetição e liberação do vídeo, use `python3 tests/verify_video_opening.py --display` com o módulo QtMultimedia instalado e uma sessão gráfica ativa.
