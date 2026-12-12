# Carregador opcional da sessão Hyprland

Tela de preparação após autenticar no SDDM. O mesmo diagrama MAGI aparece durante a autenticação e na entrada da sessão Hyprland. O SDDM não executa aplicativos com a conta do usuário: o carregador da sessão assume as verificações e só confirma 100% depois de preparar wallpaper, barra, portal, notificações, agente Polkit, terminal e Chrome.

![Animação da recuperação MAGI](../../docs/images/carregamento-magi.gif)

[Prévia Full HD da invasão em MP4, a 30 fps](../../docs/images/carregamento-magi.mp4) e [imagem em 4K](../../docs/images/magi-invasao-4k.png). As trilhas vermelhas têm ramificações retangulares, contornos pretos e recortes azuis. O texto usa renderização escalável, o Canvas recebe amostragem adicional nos contornos e as scanlines são discretas. Para regenerar as prévias, use `python3 scripts/generate_recovery_video.py`.

A corrupção e a limpeza são efeitos visuais, não um diagnóstico de infecção. A porcentagem combina os marcos de preparação da sessão com uma sequência de cerca de 6 segundos no mínimo, incluindo 1,3 segundo mostrando o estado azul restaurado a 100%. Se os serviços demorarem, a animação aguarda. Uma falha nunca recebe 100%: fica indicada na tela e no log. Após 25 segundos aparece um aviso de tempo limite; Escape permite revelar o desktop sem declarar sucesso.

A cena mantém os três núcleos originais: BALTHASAR, CASPER e MELCHIOR. A corrupção avança da direita para a esquerda por uma árvore de circuitos ramificados; os caminhos são tomados primeiro e a infecção depois se espalha pelas áreas adjacentes. Ao atingir 99%, apenas uma pequena célula azul permanece intacta no canto inferior esquerdo, na última fila do CASPER·3. A barra e o número principais ficam azuis em 1% durante a corrupção. Depois da pausa, a recuperação nasce nessa célula: a onda azul percorre as ramificações do CASPER, atravessa as conexões MAGI e alcança os demais núcleos. Os blocos vermelhos só se desfazem quando a onda os alcança. A recuperação visual leva 600 ms e a barra sobe rapidamente. Se os serviços ainda não estiverem prontos, a recuperação fica em 99% com indicação de espera. Só confirma 100% e revela o desktop após a prontidão real. A cena e o gerador `InvasionCircuit.js` são compartilhados com os componentes do SDDM.

Este extra foi criado para uma configuração de Hyprland com `swww`, `waybar`, `hypridle`, `swaync`, portal e agente Polkit. Requer Python 3 com PyQt6 Qt Quick. Pré-inicia o Chrome no perfil padrão sem janela e mantém um servidor Kitty para reutilização por `kitty --single-instance`. Isso usa memória em segundo plano e não garante que sites, extensões ou comandos do shell sejam instantâneos.

## Prévia sem iniciar serviços

```bash
python3 extras/session-loader/loader.py --preview
```

## Integração manual

Copie `Loader.qml`, `InvasionCircuit.js`, `loader.py` e o diretório `fonts` para `~/.local/share/magi-session-loader/`. Configure uma única chamada de inicialização na sua sessão, ajustando o formato à sua versão do Hyprland. Para configurações tradicionais:

```ini
exec-once = /usr/bin/python3 $HOME/.local/share/magi-session-loader/loader.py
```

Para configurações Lua com a API `hl`:

```lua
hl.on('hyprland.start', function()
    hl.exec_cmd('/usr/bin/python3 "' .. os.getenv('HOME') .. '/.local/share/magi-session-loader/loader.py"')
end)
```

A configuração Lua depende da versão instalada do Hyprland. Evite manter chamadas duplicadas aos mesmos serviços em outros hooks de inicialização.

A imagem é obtida de `~/.local/state/wallpaper-current` ou de `~/.config/waypaper/config.ini`, e aplicada com `swww` sem transição na entrada. As configurações de cores existentes são preservadas. O log fica em `$XDG_RUNTIME_DIR/magi-session-start.log`.

Este diretório é opcional e não modifica a configuração do Hyprland automaticamente.

## Preparação em segundo plano

O Chrome usa `--no-startup-window --keep-alive-for-test`, com o mesmo backend X11 do launcher existente. O segundo argumento é uma opção interna do Chromium para manter o processo vivo sem janela; a prontidão verifica o PID do perfil e seu socket local. Não abre portas de depuração, não altera preferências e não abre páginas. Se o usuário encerrar o processo do navegador, o próximo lançamento será frio novamente.

O Kitty instalado neste computador não oferece `--start-as=hidden`. Sua primeira janela fica no workspace especial `magi-warmup`, não exibido no desktop. Na configuração Lua, antes do hook de início, use:

```lua
hl.window_rule({name='magi-kitty-warmup',match={class='^magi-kitty-warmup$'},workspace='special:magi-warmup silent',no_initial_focus=true})
```

Em Hyprland com configuração tradicional, crie a regra equivalente para essa classe. Os atalhos normais de terminal precisam usar `kitty --single-instance` para reutilizar esse processo. A janela reservada não deve ser movida para um workspace comum.

Verificação real sem cobrir a tela (inicia os serviços e pré-carrega os aplicativos):

```bash
python3 extras/session-loader/loader.py --prepare-only
```

A prévia usa um log separado para preservar o diagnóstico da entrada real.

Referências: [CLI do Kitty](https://sw.kovidgoyal.net/kitty/invocation/), [opções do Chromium](https://github.com/chromium/chromium/blob/main/chrome/common/chrome_switches.h), [regras do Hyprland](https://wiki.hypr.land/configuring/core/rules/window-rules/).

## Dois monitores

O carregador cria uma janela por saída, com títulos distintos (`MAGI Session Loader / DP-3`, por exemplo), e aguarda todas concluírem antes de sair. No Wayland, a configuração do compositor deve fixar cada título à saída correspondente: `setScreen()` sozinho não garante o posicionamento.

Exemplo para Hyprland Lua, uma regra por saída conectada:

```lua
hl.window_rule({name='magi-output-DP-3',match={class='^magi-session-loader$',title='^MAGI Session Loader / DP-3$'},monitor='DP-3',float=true,fullscreen=true,opacity='1.0 1.0'})
hl.window_rule({name='magi-output-HDMI-A-1',match={class='^magi-session-loader$',title='^MAGI Session Loader / HDMI-A-1$'},monitor='HDMI-A-1',float=true,fullscreen=true,opacity='1.0 1.0'})
```

O ritmo da animação é definido por `minimumDuration: 5000` e a permanência final em azul por `completedHoldDuration: 1300`, em `Loader.qml`. Se as verificações demorarem mais, a tela continua aguardando. A versão do diagrama usada pelo SDDM mantém a mesma duração mínima.

## Waybar durante o carregamento

O carregador oculta temporariamente as barras visíveis nos dois monitores usando o comportamento padrão de `SIGUSR1` do Waybar. O processo continua executando e suas superfícies continuam disponíveis para a verificação de prontidão. A visibilidade é restaurada ao concluir, pressionar Escape ou receber SIGTERM/SIGINT. Cada sinal enviado para ocultar recebe um sinal correspondente para restaurar, conferindo a identidade do processo e evitando restauração duplicada. A camada do compositor não é usada como indicador de visibilidade: a Waybar pode ficar oculta sem sair da camada superior.

Isso requer o comportamento padrão de `on-sigusr1` (`toggle`) na configuração do Waybar. A implementação verifica as camadas pelo Hyprland e não altera o arquivo de configuração da barra. Referência: [sinais do Waybar](https://github.com/Alexays/Waybar/blob/master/man/waybar.5.scd.in#signals).
