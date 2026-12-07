#!/usr/bin/python3
"""Cover Hyprland startup until wallpaper, bar, portals and XWayland respond."""
import argparse
import configparser
import fcntl
import json
import os
from pathlib import Path
import subprocess
import sys
import threading
import time
from PyQt6.QtCore import QObject, QTimer, QUrl, Qt, pyqtSignal
from PyQt6.QtGui import QGuiApplication
from PyQt6.QtQuick import QQuickView

BASE = Path(__file__).resolve().parent
HOME_DIR = Path.home()
RUNTIME = Path(os.environ.get('XDG_RUNTIME_DIR', '/tmp'))
os.environ['PATH'] = str(HOME_DIR / '.local/bin') + ':' + os.environ.get('PATH', '')

class Events(QObject):
    progress = pyqtSignal(str, float)
    done = pyqtSignal()

class Startup:
    def __init__(self, events, log):
        self.events, self.log = events, log
        self.started = time.monotonic()
        self.warnings = []

    def report(self, message, value):
        print(f'{time.monotonic() - self.started:.2f}s {message}', file=self.log, flush=True)
        self.events.progress.emit(message, value)

    def run(self, args, timeout=3):
        try:
            return subprocess.run(args, capture_output=True, text=True, timeout=timeout)
        except (OSError, subprocess.TimeoutExpired) as error:
            print(f'{args[0]}: {error}', file=self.log, flush=True)
            return None

    def running(self, process):
        result = self.run(['pgrep', '-u', str(os.getuid()), '-x', process])
        return result is not None and result.returncode == 0

    def spawn(self, command, process):
        if not self.running(process):
            try:
                subprocess.Popen(command, stdin=subprocess.DEVNULL, stdout=self.log, stderr=self.log, start_new_session=True)
            except OSError as error:
                self.warnings.append(str(error))

    def wait(self, check, seconds):
        deadline = time.monotonic() + seconds
        while time.monotonic() < deadline:
            if check(): return True
            time.sleep(0.15)
        return False

    def wallpaper_path(self):
        state = HOME_DIR / '.local/state/wallpaper-current'
        if state.is_file():
            candidate = Path(state.read_text().strip()).expanduser()
            if candidate.is_file(): return candidate
        config = configparser.ConfigParser(interpolation=None)
        config.read(HOME_DIR / '.config/waypaper/config.ini')
        candidate = Path(config.get('Settings', 'wallpaper', fallback='')).expanduser()
        return candidate if candidate.is_file() else None

    def wallpaper_ready(self, path=None):
        result = self.run(['swww', 'query'], timeout=1)
        if result is None or result.returncode != 0: return False
        lines = [line for line in result.stdout.splitlines() if 'currently displaying:' in line]
        return bool(lines) and (path is None or all('image: ' + str(path) in line for line in lines))

    def bar_ready(self):
        result = self.run(['hyprctl', '-j', 'layers'], timeout=1)
        if result is None or result.returncode != 0: return False
        try:
            outputs = json.loads(result.stdout)
            return bool(outputs) and all(any(layer.get('namespace') == 'waybar' for entries in output.get('levels', {}).values() for layer in entries) for output in outputs.values())
        except (ValueError, AttributeError, TypeError): return False

    def initialize(self):
        try:
            self.report('CONECTANDO SERVIÇOS DA SESSÃO', 0.10)
            variables = [key for key in ('WAYLAND_DISPLAY', 'DISPLAY', 'XDG_CURRENT_DESKTOP', 'XDG_SESSION_TYPE', 'HYPRLAND_INSTANCE_SIGNATURE') if key in os.environ]
            self.run(['dbus-update-activation-environment', '--systemd'] + variables)
            self.run(['systemctl', '--user', 'start', '--no-block', 'hyprpolkitagent.service', 'xdg-desktop-portal.service'])
            self.spawn(['swww-daemon'], 'swww-daemon')
            for command in ('hypridle', 'waybar', 'swaync'):
                self.spawn([command], command)
            self.report('RESTAURANDO WALLPAPER', 0.35)
            path = self.wallpaper_path()
            if self.wait(self.wallpaper_ready, 5) and path is not None:
                if not self.wallpaper_ready(path):
                    self.run(['swww', 'img', str(path), '--transition-type', 'none'], timeout=5)
                if not self.wait(lambda: self.wallpaper_ready(path), 2): self.warnings.append('Wallpaper não confirmou prontidão')
            else:
                self.warnings.append('Wallpaper ausente ou daemon indisponível')
            self.report('PREPARANDO BARRA E APLICATIVOS', 0.65)
            if not self.wait(self.bar_ready, 5): self.warnings.append('Waybar não confirmou prontidão')
            # Activate portals and the XWayland display used by Chrome before exposing the desktop.
            result = self.run(['gdbus', 'call', '--session', '--dest', 'org.freedesktop.portal.Desktop', '--object-path', '/org/freedesktop/portal/desktop', '--method', 'org.freedesktop.DBus.Peer.Ping'], timeout=4)
            if result is None or result.returncode != 0: self.warnings.append('Portal indisponível')
            if os.environ.get('DISPLAY'):
                result = self.run(['xdpyinfo'], timeout=3)
                if result is None or result.returncode != 0: self.warnings.append('XWayland indisponível')
            self.report('SESSÃO PRONTA' if not self.warnings else 'CONTINUANDO COM AVISOS', 1.0)
        except Exception as error:
            self.warnings.append(str(error))
        finally:
            for warning in self.warnings: print('AVISO:', warning, file=self.log, flush=True)
            self.events.done.emit()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--preview', action='store_true', help='Show animation without starting or changing services')
    parser.add_argument('--screenshot')
    args = parser.parse_args()
    lock = open(RUNTIME / 'magi-session-loader.lock', 'w')
    try: fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError: return 0
    app = QGuiApplication(sys.argv[:1])
    app.setDesktopFileName('magi-session-loader')
    events = Events()
    windows = []
    screens = app.screens() if not args.screenshot else app.screens()[:1]
    for screen in screens:
        view = QQuickView()
        view.setScreen(screen)
        view.setTitle('MAGI Session Loader')
        view.setFlags(Qt.WindowType.Window | Qt.WindowType.FramelessWindowHint)
        view.setResizeMode(QQuickView.ResizeMode.SizeRootObjectToView)
        view.setSource(QUrl.fromLocalFile(str(BASE / 'Loader.qml')))
        if view.status() == QQuickView.Status.Error: return 1
        if args.screenshot:
            view.resize(1920, 1080)
            view.show()
        else:
            view.showFullScreen()
        view.rootObject().skipRequested.connect(lambda: [window.hide() for window in windows])
        windows.append(view)
    def update(message, progress):
        for view in windows:
            view.rootObject().setProperty('statusText', message)
            view.rootObject().setProperty('progress', progress)
    events.progress.connect(update)
    events.done.connect(lambda: QTimer.singleShot(200, app.quit))
    app.setQuitOnLastWindowClosed(False)
    log = open(RUNTIME / 'magi-session-start.log', 'w', buffering=1)
    if args.preview or args.screenshot:
        for delay, text, value in [(300, 'CONECTANDO SERVIÇOS DA SESSÃO', .15), (900, 'RESTAURANDO WALLPAPER', .4), (1700, 'PREPARANDO BARRA E APLICATIVOS', .75), (2800, 'SESSÃO PRONTA', 1.0)]:
            QTimer.singleShot(delay, lambda text=text, value=value: update(text, value))
        if args.screenshot:
            QTimer.singleShot(1900, lambda: windows[0].grabWindow().save(args.screenshot))
        QTimer.singleShot(3200, app.quit)
    else:
        startup = Startup(events, log)
        QTimer.singleShot(120, lambda: threading.Thread(target=startup.initialize, daemon=True).start())
    # A failed dependency must never trap the user behind a loading screen.
    QTimer.singleShot(25000, app.quit)
    return app.exec()

if __name__ == '__main__':
    raise SystemExit(main())
