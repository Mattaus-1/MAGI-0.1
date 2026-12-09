#!/usr/bin/python3
"""Cover Hyprland startup until wallpaper, bar, portals and XWayland respond."""
import argparse
import atexit
from concurrent.futures import ThreadPoolExecutor, as_completed
import shutil
import configparser
import fcntl
import json
import os
import signal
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
    failed = pyqtSignal(str)

class BarCover:
    """Temporarily lower visible Waybar surfaces without restarting their process.

    Waybar's default SIGUSR1 toggles top -> bottom/invisible. The layers remain
    mapped, so readiness checks still work. Only bars lowered by us are restored.
    """
    def __init__(self):
        self.lowered = {}

    def surfaces(self):
        try:
            result = subprocess.run(['hyprctl', '-j', 'layers'], capture_output=True,
                                    text=True, timeout=1, check=True)
            return [(int(level), layer['pid'])
                    for output in json.loads(result.stdout).values()
                    for level, entries in output.get('levels', {}).items()
                    for layer in entries if layer.get('namespace') == 'waybar']
        except (OSError, subprocess.SubprocessError, ValueError, KeyError, TypeError):
            return []

    def identity(self, pid):
        # Compare process start time as well as PID before restoring visibility.
        try:
            path = Path('/proc') / str(pid)
            if (path / 'comm').read_text().strip() != 'waybar': return None
            return (path / 'stat').read_text().rsplit(')', 1)[1].split()[19]
        except (OSError, IndexError): return None

    def hide_visible(self):
        for level, pid in self.surfaces():
            if level < 2 or pid in self.lowered: continue
            identity = self.identity(pid)
            if identity is None: continue
            try:
                os.kill(pid, signal.SIGUSR1)
                self.lowered[pid] = identity
            except ProcessLookupError: pass

    def restore(self):
        levels = {}
        for level, pid in self.surfaces():
            levels[pid] = max(level, levels.get(pid, -1))
        for pid, identity in self.lowered.items():
            if levels.get(pid, 2) >= 2 or self.identity(pid) != identity: continue
            try: os.kill(pid, signal.SIGUSR1)
            except ProcessLookupError: pass
        self.lowered.clear()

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

    def clients(self):
        result = self.run(['hyprctl', '-j', 'clients'], timeout=1)
        try: return json.loads(result.stdout) if result and result.returncode == 0 else []
        except (ValueError, TypeError): return []

    def terminal_ready(self):
        # Reuse Kitty's default single-instance group used by SUPER+Return.
        # This installed Kitty lacks --start-as=hidden; a silent special workspace
        # keeps its first window out of the desktop without changing bindings.
        if self.running('kitty'): return True
        try:
            subprocess.Popen(['kitty', '--single-instance', '--class', 'magi-kitty-warmup'],
                stdin=subprocess.DEVNULL, stdout=self.log, stderr=self.log,
                start_new_session=True)
        except OSError: return False
        if not self.wait(lambda: any(c.get('class') == 'magi-kitty-warmup' for c in self.clients()), 7): return False
        # The installed window rule places it silently from the first frame.
        # Verify that condition rather than accepting any mapped terminal.
        result = self.run(['hyprctl', 'dispatch',
            'hl.dsp.window.move({workspace="special:magi-warmup", '
            'window="class:^(magi-kitty-warmup)$", follow=false})'])
        if result is None or 'error' in result.stdout.lower():
            self.run(['hyprctl', 'dispatch', 'movetoworkspacesilent',
                      'special:magi-warmup,class:^(magi-kitty-warmup)$'])
        return self.wait(lambda: any(c.get('class') == 'magi-kitty-warmup'
            and c.get('workspace', {}).get('name') == 'special:magi-warmup'
            for c in self.clients()), 2)

    def chrome_ready(self):
        chrome = shutil.which('google-chrome-stable')
        if not chrome: return False
        profile = HOME_DIR / '.config/google-chrome'
        def responsive():
            # Check the real default-profile IPC socket, not an unrelated Chrome PID.
            try:
                # The lock identifies the default-profile browser, while the
                # socket must already be bound. Do not send malformed IPC probes.
                pid = int((profile / 'SingletonLock').readlink().name.rsplit('-', 1)[1])
                command = (Path('/proc') / str(pid) / 'cmdline').read_bytes().split(b'\0')
                return ((profile / 'SingletonSocket').is_socket()
                        and command and b'chrome' in command[0]
                        and not any(part.startswith(b'--type=') for part in command))
            except (OSError, ValueError, IndexError): return False
        if responsive(): return True
        try:
            # Chromium's keep-alive switch preserves the warmed browser without
            # opening a window even when no background extensions are installed.
            subprocess.Popen([chrome, '--ozone-platform=x11', '--no-startup-window',
                '--keep-alive-for-test'], stdin=subprocess.DEVNULL,
                stdout=self.log, stderr=self.log, start_new_session=True)
        except OSError: return False
        return self.wait(responsive, 10)

    def prepare_wallpaper(self):
        path = self.wallpaper_path()
        if path is None or not self.wait(self.wallpaper_ready, 5): return False
        if not self.wallpaper_ready(path):
            self.run(['swww', 'img', str(path), '--transition-type', 'none'], timeout=5)
        return self.wait(lambda: self.wallpaper_ready(path), 2)

    def portal_ready(self):
        result = self.run(['gdbus', 'call', '--session', '--dest',
            'org.freedesktop.portal.Desktop', '--object-path',
            '/org/freedesktop/portal/desktop', '--method',
            'org.freedesktop.DBus.Peer.Ping'], timeout=5)
        return result is not None and result.returncode == 0

    def xwayland_ready(self):
        if not os.environ.get('DISPLAY'): return False
        result = self.run(['xdpyinfo'], timeout=4)
        return result is not None and result.returncode == 0

    def initialize(self):
        try:
            self.report('CONECTANDO SERVIÇOS DA SESSÃO', 0.04)
            variables = [key for key in ('WAYLAND_DISPLAY', 'DISPLAY', 'XDG_CURRENT_DESKTOP', 'XDG_SESSION_TYPE', 'HYPRLAND_INSTANCE_SIGNATURE') if key in os.environ]
            self.run(['dbus-update-activation-environment', '--systemd'] + variables)
            self.run(['systemctl', '--user', 'start', '--no-block', 'hyprpolkitagent.service', 'xdg-desktop-portal.service'])
            self.spawn(['swww-daemon'], 'swww-daemon')
            for command in ('hypridle', 'waybar', 'swaync'):
                self.spawn([command], command)
            tasks = {
                'WALLPAPER': self.prepare_wallpaper,
                'BARRA': lambda: self.wait(self.bar_ready, 6),
                'PORTAL': self.portal_ready,
                'TERMINAL': self.terminal_ready,
                # Chrome uses the same X11 backend as the existing launcher.
                'CHROME': lambda: self.xwayland_ready() and self.chrome_ready(),
                'NOTIFICAÇÕES': lambda: self.wait(lambda: self.running('swaync'), 5),
                'AGENTE DE AUTENTICAÇÃO': lambda: self.wait(lambda: self.running('hyprpolkitagent'), 5),
            }
            completed = 0
            with ThreadPoolExecutor(max_workers=len(tasks)) as executor:
                pending = {executor.submit(check): name for name, check in tasks.items()}
                for future in as_completed(pending):
                    name = pending[future]
                    try: ready = bool(future.result())
                    except Exception as error:
                        ready = False
                        print(f'{name}: {error}', file=self.log, flush=True)
                    if ready: completed += 1
                    else: self.warnings.append(name + ' não confirmou prontidão')
                    self.report(name + (' PRONTO' if ready else ' PENDENTE'),
                                .04 + .90 * completed / len(tasks))
        except Exception as error:
            self.warnings.append(str(error))
        finally:
            for warning in self.warnings: print('AVISO:', warning, file=self.log, flush=True)
            # Never claim 100% if a required component failed its readiness check.
            if self.warnings:
                self.report('FALHA NA PREPARAÇÃO · ESC PARA CONTINUAR', .94)
                self.events.failed.emit('; '.join(self.warnings))
            else:
                self.report('SESSÃO E APLICATIVOS PRONTOS', 1.0)
                self.events.done.emit()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--preview', action='store_true', help='Show animation without starting or changing services')
    parser.add_argument('--screenshot')
    parser.add_argument('--prepare-only', action='store_true', help='Prepare session/apps without covering the desktop')
    args = parser.parse_args()
    lock = open(RUNTIME / 'magi-session-loader.lock', 'w')
    try: fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError: return 0
    if args.prepare_only:
        from PyQt6.QtCore import QCoreApplication
        app = QCoreApplication(sys.argv[:1])
        events = Events()
        events.progress.connect(lambda message, value: print(f'{value:.0%} {message}', flush=True))
        events.done.connect(app.quit)
        events.failed.connect(app.quit)
        with open(RUNTIME / 'magi-session-start.log', 'w', buffering=1) as log:
            startup = Startup(events, log)
            QTimer.singleShot(0, lambda: threading.Thread(target=startup.initialize, daemon=True).start())
            app.exec()
            return int(bool(startup.warnings))
    app = QGuiApplication(sys.argv[:1])
    app.setDesktopFileName('magi-session-loader')
    bar_cover = BarCover()
    cover_timer = QTimer()
    if not args.screenshot:
        bar_cover.hide_visible()
        cover_timer.setInterval(100)
        cover_timer.timeout.connect(bar_cover.hide_visible)
        cover_timer.start()
        def restore_bar():
            cover_timer.stop()
            bar_cover.restore()
        app.aboutToQuit.connect(restore_bar)
        atexit.register(restore_bar)
        signal.signal(signal.SIGTERM, lambda *_: app.quit())
        signal.signal(signal.SIGINT, lambda *_: app.quit())
    else:
        restore_bar = lambda: None
    events = Events()
    windows = []
    skipped = [False]
    def skip_cover():
        skipped[0] = True
        for window in windows: window.hide()
        restore_bar()
        if any(window.rootObject().property('failureText') for window in windows): app.quit()
    events.done.connect(lambda: app.quit() if skipped[0] else None)
    events.failed.connect(lambda message: app.quit() if skipped[0] else None)
    # Wayland compositors choose output placement; title-specific Hyprland
    # rules complement setScreen instead of placing both windows on the focus output.
    latest = ["CONECTANDO SERVIÇOS DA SESSÃO", 0.0]
    completed_screens = set()
    started_ms = time.time() * 1000
    def finish_screen(view):
        completed_screens.add(view.screen().name())
        if windows and all(w.screen().name() in completed_screens for w in windows):
            app.quit()
    def add_screen(screen):
        if any(w.screen() == screen for w in windows): return
        view = QQuickView()
        view.setScreen(screen)
        view.setTitle('MAGI Session Loader / ' + screen.name())
        view.setFlags(Qt.WindowType.Window | Qt.WindowType.FramelessWindowHint | Qt.WindowType.WindowStaysOnTopHint)
        view.setResizeMode(QQuickView.ResizeMode.SizeRootObjectToView)
        view.setSource(QUrl.fromLocalFile(str(BASE / 'Loader.qml')))
        if view.status() == QQuickView.Status.Error:
            raise RuntimeError('Falha ao abrir carregador em ' + screen.name())
        view.rootObject().setProperty('started', started_ms)
        view.rootObject().setProperty('statusText', latest[0])
        view.rootObject().setProperty('progress', latest[1])
        view.rootObject().skipRequested.connect(skip_cover)
        view.rootObject().recoveryFinished.connect(lambda view=view: finish_screen(view))
        windows.append(view)
        if args.screenshot:
            view.resize(1920, 1080)
            view.show()
        else:
            view.setGeometry(screen.geometry())
            view.showFullScreen()
    def remove_screen(screen):
        for view in list(windows):
            if view.screen() == screen:
                windows.remove(view)
                view.hide()
                view.deleteLater()
    for screen in (app.screens()[:1] if args.screenshot else app.screens()):
        add_screen(screen)
    if not args.screenshot:
        app.screenAdded.connect(add_screen)
        app.screenRemoved.connect(remove_screen)
    def update(message, progress):
        latest[:] = [message, progress]
        for view in windows:
            view.rootObject().setProperty('statusText', message)
            view.rootObject().setProperty('progress', progress)
    events.progress.connect(update)
    def show_failure(message):
        if skipped[0]:
            app.quit()
            return
        for view in windows:
            view.rootObject().setProperty('failureText', message)
    events.failed.connect(show_failure)
    # Only expose the desktop after the visual recovery also reaches 100%.
    # Startup reports 1.0 in its finally block, including degraded startup.
    app.setQuitOnLastWindowClosed(False)
    log = open(RUNTIME / ('magi-session-preview.log' if args.preview or args.screenshot else 'magi-session-start.log'), 'w', buffering=1)
    if args.preview or args.screenshot:
        for delay, text, value in [(300, 'CONECTANDO SERVIÇOS DA SESSÃO', .15), (900, 'RESTAURANDO WALLPAPER', .4), (1700, 'PREPARANDO BARRA E APLICATIVOS', .75), (2800, 'SESSÃO PRONTA', 1.0)]:
            QTimer.singleShot(delay, lambda text=text, value=value: update(text, value))
        if args.screenshot:
            QTimer.singleShot(3500, lambda: windows[0].grabWindow().save(args.screenshot))
        QTimer.singleShot(10000, app.quit)
    else:
        startup = Startup(events, log)
        QTimer.singleShot(120, lambda: threading.Thread(target=startup.initialize, daemon=True).start())
    # A timeout is explicit and never reports a false successful 100%.
    QTimer.singleShot(25000, lambda: show_failure('TEMPO LIMITE · ESC PARA CONTINUAR') if any(not w.rootObject().property('completionSent') for w in windows) else None)
    return app.exec()

if __name__ == '__main__':
    raise SystemExit(main())
