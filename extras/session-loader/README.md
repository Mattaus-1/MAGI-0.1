# Carregador opcional da sessão Hyprland

Uma tela local de preparação da sessão, separada do tema SDDM. Verifica wallpaper, Waybar, portal de aplicativos e XWayland, e se fecha quando as verificações terminam. Esc mostra o desktop antes do término; há um limite de 25 segundos para a tela.

![Prévia do carregador](../../docs/images/carregamento-hyprland.png)

Este extra foi criado para uma configuração de Hyprland com `swww`, `waybar`, `hypridle`, `swaync`, portal e agente Polkit. Requer Python 3 com PyQt6 Qt Quick. Não pré-abre o Chrome nem garante reduzir o tempo de inicialização do navegador.

## Prévia sem iniciar serviços

```bash
python3 extras/session-loader/loader.py --preview
```

## Integração manual

Copie os arquivos e fontes para `~/.local/share/magi-session-loader/`. Configure uma única chamada de inicialização na sua sessão, ajustando o formato à sua versão do Hyprland. Para configurações tradicionais:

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
