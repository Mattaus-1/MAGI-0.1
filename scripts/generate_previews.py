import os
os.environ['QT_QPA_PLATFORM'] = 'offscreen'
os.environ['QT_QUICK_BACKEND'] = 'software'
from pathlib import Path
from PyQt6.QtCore import QAbstractListModel, QModelIndex, QObject, QTimer, QUrl, pyqtProperty, pyqtSignal, QStringListModel
from PyQt6.QtGui import QGuiApplication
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
view.setSource(QUrl.fromLocalFile(str(Path(__file__).resolve().parents[1] / 'theme/Main.qml')))
if view.status() == QQuickView.Status.Error:
    raise RuntimeError('Falha no carregamento do tema')
view.show()
assert view.rootObject().property('sessionIdx') == 1, 'Hyprland não selecionado'
assert view.rootObject().property('selectedSessionName') == 'HYPRLAND'
print('Sessão padrão validada: HYPRLAND', flush=True)
def capture(name):
    target = str(Path(__file__).resolve().parents[1] / 'docs/images' / name)
    if not view.grabWindow().save(target): raise RuntimeError('Falha na captura')
    print(target, flush=True)
if '--abertura-gif' in __import__('sys').argv:
    from PyQt6.QtCore import QBuffer, QIODevice
    from PIL import Image
    import io
    opening_frames = []
    def record_opening():
        buffer = QBuffer()
        buffer.open(QIODevice.OpenModeFlag.WriteOnly)
        view.grabWindow().scaledToWidth(1008).save(buffer, 'PNG')
        opening_frames.append(Image.open(io.BytesIO(bytes(buffer.data()))).convert('RGB'))
    for i in range(36):
        QTimer.singleShot(1200 + i * 100, record_opening)
    def save_opening():
        assert opening_frames[0].tobytes() != opening_frames[-1].tobytes(), 'Animação estática'
        target = str(Path(__file__).resolve().parents[1] / 'docs/images/abertura-globo-animado.gif')
        opening_frames[0].save(target, save_all=True, append_images=opening_frames[1:], duration=100, loop=0)
        print(target, flush=True)
    QTimer.singleShot(5100, save_opening)
QTimer.singleShot(1000, lambda: capture('seele-abertura.png'))
def continue_opening():
    from PyQt6.QtCore import Qt, QPoint
    from PyQt6.QtTest import QTest
    splash = view.rootObject().findChild(QObject, 'openingSplash')
    assert splash.property('visible'), 'Abertura avançou sem tecla'
    QTest.mouseClick(view, Qt.MouseButton.LeftButton, pos=QPoint(960, 540))
    assert splash.property('visible'), 'Clique dispensou abertura'
    QTest.keyClick(view, Qt.Key.Key_Space)
    assert splash.property('globeAngle') > 0
    assert splash.property('terminalTick') > 0
    print('Rotação, caracteres e espera por tecla validados', flush=True)
def check_opening_closed():
    from PyQt6.QtTest import QTest
    splash = view.rootObject().findChild(QObject, 'openingSplash')
    for _ in range(120):
        if not splash.property('visible'): break
        QTest.qWait(25)
    assert not splash.property('visible')
    capture('seele-login.png')
    print('Avanço por tecla validado', flush=True)
QTimer.singleShot(6000, continue_opening)
QTimer.singleShot(6800, check_opening_closed)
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
    QTimer.singleShot(8800, lambda: capture('seele-login.png'))
    QTimer.singleShot(9100, app.quit)
app.exec()
