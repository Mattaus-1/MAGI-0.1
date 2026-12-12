import os
os.environ['QT_QPA_PLATFORM'] = 'offscreen'
os.environ['QT_QUICK_BACKEND'] = 'software'
from pathlib import Path
from PyQt6.QtCore import QAbstractListModel, QModelIndex, QObject, QTimer, QUrl, pyqtProperty, pyqtSignal, QStringListModel, Qt
from PyQt6.QtGui import QGuiApplication, QImage
from PyQt6.QtQuick import QQuickView

class Users(QAbstractListModel):
    def rowCount(self, parent=QModelIndex()): return 1
    def roleNames(self): return {257: b'name', 258: b'realName'}
    def data(self, index, role): return {257: 'magi-demo', 258: 'Demo'}.get(role)
    @pyqtProperty(str, constant=True)
    def lastUser(self): return 'magi-demo'

class Sessions(QAbstractListModel):
    entries = [('GNOME', 'gnome.desktop'), ('Hyprland', 'hyprland.desktop'), ('Hyprland (uwsm-managed)', 'hyprland-uwsm.desktop')]
    def rowCount(self, parent=QModelIndex()): return len(self.entries)
    def roleNames(self): return {257: b'name', 258: b'file'}
    def data(self, index, role):
        return self.entries[index.row()][{257: 0, 258: 1}[role]] if role in (257, 258) else None
    @pyqtProperty(int, constant=True)
    def lastIndex(self): return 0

class Greeter(QObject):
    loginFailed = pyqtSignal()
    loginSucceeded = pyqtSignal()

(Path(__file__).resolve().parents[1] / 'docs/images').mkdir(parents=True, exist_ok=True)
app = QGuiApplication([])
view = QQuickView()
users, sessions, greeter = Users(), Sessions(), Greeter()
view.rootContext().setContextProperty('userModel', users)
view.rootContext().setContextProperty('sessionModel', sessions)
view.rootContext().setContextProperty('sddm', greeter)
view.setResizeMode(QQuickView.ResizeMode.SizeRootObjectToView)
view.resize(1920, 1080)
view.rootContext().setContextProperty('magiSyncChannel', 'isolated-'+__import__('uuid').uuid4().hex)
view.rootContext().setContextProperty('magiProceduralOpening', True)
view.rootContext().setContextProperty('magiOpeningAutoAdvance', False)
view.setSource(QUrl.fromLocalFile(str(Path(__file__).resolve().parents[1] / 'theme/Main.qml')))
if view.status() == QQuickView.Status.Error:
    raise RuntimeError('Falha no carregamento do tema')
view.show()
assert view.rootObject().property('sessionIdx') == 1, 'Hyprland não selecionado'
assert view.rootObject().property('selectedSessionName') == 'HYPRLAND'
print('Sessão padrão validada: HYPRLAND', flush=True)
pending_captures = {}
def capture(name):
    # Preserve a raw screenshot now; compress PNGs after the event loop ends.
    pending_captures[name] = view.grabWindow().copy()
if '--abertura-gif' in __import__('sys').argv:
    from PyQt6.QtCore import QBuffer, QIODevice
    from PIL import Image
    import io
    import time
    opening_frames = []
    convergence_samples = []
    mixing_samples = []
    frame_times = []
    def record_opening():
        # Raw pixels avoid PNG encoding/decoding in the render loop. A single
        # precise timer prevents hundreds of coalesced single-shot callbacks.
        shot = view.grabWindow().scaledToWidth(1008).convertToFormat(QImage.Format.Format_RGBA8888)
        bits = shot.bits(); bits.setsize(shot.sizeInBytes())
        opening_frames.append(Image.frombytes('RGBA',(shot.width(),shot.height()),
            bytes(bits),'raw','RGBA',shot.bytesPerLine()).convert('RGB'))
        frame_times.append(time.monotonic())
        splash = view.rootObject().findChild(QObject, 'proceduralOpening')
        convergence_samples.append(splash.property('fieldConvergence'))
        mixing_samples.append(splash.property('fieldMixing'))
    recorder = QTimer()
    recorder.setTimerType(Qt.TimerType.PreciseTimer)
    recorder.setInterval(50)
    recorder.timeout.connect(record_opening)
    QTimer.singleShot(100,recorder.start)
    QTimer.singleShot(6500,recorder.stop)
    def save_opening():
        peak = max(convergence_samples)
        peak_at = convergence_samples.index(peak)
        assert max(mixing_samples) > .999, 'Entrelaçamento não foi ativado'
        assert min(mixing_samples[peak_at:]) < .01, 'Entrelaçamento não se desfez'
        assert peak > .999, 'Curvas não se encontraram'
        assert min(convergence_samples[peak_at:]) < .1, 'Curvas não se separaram novamente'
        assert opening_frames[0].tobytes() != opening_frames[-1].tobytes(), 'Animação estática'
        target = str(Path(__file__).resolve().parents[1] / 'docs/images/abertura-globo-animado.gif')
        durations = [max(10,round((b-a)*100)*10) for a,b in zip(frame_times,frame_times[1:])] + [50]
        opening_frames[0].save(target, save_all=True, append_images=opening_frames[1:], duration=durations, loop=0)
        print(target, flush=True)
        print('Captured frames:',len(opening_frames),'max capture gap:',round(max(b-a for a,b in zip(frame_times,frame_times[1:])),3),'s',flush=True)
    # Encode after the Qt event loop to avoid delaying keyboard/fade timers.
QTimer.singleShot(4000, lambda: capture('abertura-campo.png'))
QTimer.singleShot(4700, lambda: capture('abertura-encontro.png'))
QTimer.singleShot(1000, lambda: capture('seele-abertura.png'))
def continue_opening():
    from PyQt6.QtCore import Qt, QPoint
    from PyQt6.QtTest import QTest
    splash = view.rootObject().findChild(QObject, 'openingSplash')
    assert splash.property('visible'), 'Abertura avançou sem tecla'
    QTest.mouseClick(view, Qt.MouseButton.LeftButton, pos=QPoint(960, 540))
    assert splash.property('visible'), 'Clique dispensou abertura'
    QTest.keyClick(view, Qt.Key.Key_Space)
    assert splash.property('fieldPhase') > 0
    assert splash.property('traceTick') > 0
    print('Traçados, campo e espera por tecla validados', flush=True)
def check_opening_closed():
    from PyQt6.QtTest import QTest
    splash = view.rootObject().findChild(QObject, 'openingSplash')
    for _ in range(120):
        if not splash.property('visible'): break
        QTest.qWait(25)
    assert not splash.property('visible')
    capture('nerv-login.png')
    print('Avanço por tecla validado', flush=True)
opening_input_at = 7000 if '--abertura-gif' in __import__('sys').argv else 6000
QTimer.singleShot(opening_input_at, continue_opening)
QTimer.singleShot(opening_input_at + 800, check_opening_closed)
if '--erro' in __import__('sys').argv:
    QTimer.singleShot(7400, greeter.loginFailed.emit)
    QTimer.singleShot(8800, lambda: capture('magi-emergencia.png'))
    def emergency_visible():
        alert = view.rootObject().findChild(QObject, 'emergencyOverlay')
        return alert is not None and alert.property('visible')
    def check_recovery():
        assert not emergency_visible(), 'Alerta não fechou'
        print('Falha de login e retorno automático validados', flush=True)
    QTimer.singleShot(17100, check_recovery)
    if '--gif' in __import__('sys').argv:
        from PyQt6.QtCore import QBuffer, QIODevice
        from PIL import Image
        import io
        frames = []
        def record_frame():
            buffer = QBuffer()
            buffer.open(QIODevice.OpenModeFlag.WriteOnly)
            view.grabWindow().scaledToWidth(1008).save(buffer, 'PNG')
            frames.append(Image.open(io.BytesIO(bytes(buffer.data()))).convert('RGB'))
        for i in range(66):
            QTimer.singleShot(7600 + i * 100, record_frame)
        def save_gif():
            target = str(Path(__file__).resolve().parents[1] / 'docs/images/magi-emergencia.gif')
            frames[0].save(target, save_all=True, append_images=frames[1:], duration=100, loop=0)
            print(target, flush=True)
        QTimer.singleShot(14400, save_gif)
    def check_escape():
        from PyQt6.QtTest import QTest
        from PyQt6.QtCore import Qt
        greeter.loginFailed.emit()
        QTest.keyClick(view, Qt.Key.Key_Escape)
        assert emergency_visible(), 'Alerta dispensado durante bloqueio'
        QTest.qWait(5400)
        QTest.keyClick(view, Qt.Key.Key_Escape)
        QTest.qWait(350)
        assert not emergency_visible()
        print('Bloqueio inicial e retorno por Escape validados', flush=True)
    QTimer.singleShot(17200, check_escape)
    QTimer.singleShot(23200, app.quit)
else:
    QTimer.singleShot(8800, lambda: capture('nerv-login.png'))
    QTimer.singleShot(9100, app.quit)
app.exec()
for name,shot in pending_captures.items():
    target = str(Path(__file__).resolve().parents[1] / 'docs/images' / name)
    if not shot.save(target): raise RuntimeError('Falha na captura: '+name)
    print(target,flush=True)
if '--abertura-gif' in __import__('sys').argv:
    save_opening()
