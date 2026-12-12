"""Render and verify the real recovery UI without launching session services."""
import os
os.environ['QT_QPA_PLATFORM'] = 'offscreen'
os.environ['QT_QUICK_BACKEND'] = 'software'
from pathlib import Path
import sys
from PyQt6.QtCore import QTimer, QUrl
from PyQt6.QtGui import QGuiApplication
from PyQt6.QtQuick import QQuickView
from PyQt6.QtTest import QTest
from PIL import Image

base = Path(__file__).resolve().parents[1]
output = base / 'docs/images'
app = QGuiApplication([])
view = QQuickView()
view.setResizeMode(QQuickView.ResizeMode.SizeRootObjectToView)
view.resize(1920,1080)
view.setSource(QUrl.fromLocalFile(str(base/'extras/session-loader/Loader.qml')))
assert view.status() != QQuickView.Status.Error
root = view.rootObject()
view.show()
frames, finished, failures = [], [], []
root.recoveryFinished.connect(lambda: finished.append(root.property('percent')))

def capture():
    if '--gif' not in sys.argv: return
    q = view.grabWindow().scaledToWidth(1008).convertToFormat(__import__('PyQt6.QtGui', fromlist=['QImage']).QImage.Format.Format_RGBA8888)
    ptr = q.bits(); ptr.setsize(q.sizeInBytes())
    frames.append(Image.frombytes('RGBA',(q.width(),q.height()),bytes(ptr),'raw','RGBA',q.bytesPerLine()).convert('RGB'))
recorder = QTimer(); recorder.setInterval(100); recorder.timeout.connect(capture); recorder.start()

def check_waiting():
    try:
        assert not finished, 'Desktop exposed before session readiness'
        assert root.property('percent') == 99
        assert root.property('progress') == .65
        assert root.property('balthasarRestored')
        assert view.grabWindow().save(str(output/'carregamento-magi-recuperando.png'))
        root.setProperty('progress',1.0)
        root.setProperty('statusText','SESSÃO PRONTA')
    except Exception as error:
        failures.append(error); app.quit()

def verify():
    try:
        assert finished == [100], f'Completion must occur once, at 100%: {finished}'
        recorder.stop()
        assert view.grabWindow().save(str(output/'carregamento-magi-restaurado.png'))
        for width,height in [(1280,720),(3840,2160)]:
            view.resize(width,height); QTest.qWait(120)
            assert root.width()==width and root.height()==height
            assert root.property('percent')==100
        print('PASSOU: aguarda prontidão real, recuperação até 100%, conclusão única e layout 720p/4K.')
    except Exception as error: failures.append(error)
    finally: app.quit()

QTimer.singleShot(300,lambda:root.setProperty('progress',.25))
QTimer.singleShot(1200,lambda:root.setProperty('progress',.65))
QTimer.singleShot(3500,lambda:view.grabWindow().save(str(output/'carregamento-hyprland.png')))
QTimer.singleShot(6200,check_waiting)
QTimer.singleShot(8100,verify)
app.exec()
if failures: raise AssertionError(failures)
if frames:
    frames[0].save(output/'carregamento-magi.gif', save_all=True, append_images=frames[1:],duration=100,loop=0)
    print(output/'carregamento-magi.gif')
