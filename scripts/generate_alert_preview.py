"""Render the real alert; encode the GIF after the Qt event loop has finished."""
import os
os.environ['QT_QPA_PLATFORM'] = 'offscreen'
os.environ.setdefault('QT_QUICK_BACKEND', 'software')
from pathlib import Path
import sys
import time
from PyQt6.QtCore import QTimer, QUrl, QMetaObject, Qt
from PyQt6.QtGui import QGuiApplication, QImage
from PyQt6.QtQuick import QQuickView

app = QGuiApplication([])
view = QQuickView()
view.setResizeMode(QQuickView.ResizeMode.SizeRootObjectToView)
view.resize(1920, 1080)
repository = Path(__file__).resolve().parents[1]
base = repository / 'docs/images'
base.mkdir(parents=True, exist_ok=True)
view.setSource(QUrl.fromLocalFile(str(repository / 'theme/components/EmergencyOverlay.qml')))
assert view.status() != QQuickView.Status.Error
view.show()
root = view.rootObject()
QMetaObject.invokeMethod(root, 'show')
started = time.monotonic()
frames = []
failures = []

def capture(name):
    if not view.grabWindow().save(str(base / name)):
        failures.append('Falha ao salvar ' + name)
    else:
        print(base / name, flush=True)

QTimer.singleShot(1800, lambda: capture('alerta-revisado-bloqueado.png'))
QTimer.singleShot(5800, lambda: capture('alerta-revisado-liberado.png'))
if '--gif' in sys.argv:
    from PIL import Image
    def frame():
        frame_image = view.grabWindow().scaledToWidth(1280, Qt.TransformationMode.SmoothTransformation).convertToFormat(QImage.Format.Format_RGBA8888)
        if frame_image.isNull():
            failures.append('Quadro vazio')
            return
        pixels = frame_image.bits().asstring(frame_image.sizeInBytes())
        frames.append(Image.frombytes('RGBA', (frame_image.width(), frame_image.height()), pixels, 'raw', 'RGBA', frame_image.bytesPerLine()).convert('RGB'))
    for i in range(66):
        QTimer.singleShot(200 + i * 100, frame)

def high_resolution():
    view.resize(3840, 2160)
    QTimer.singleShot(350, lambda: capture('alerta-revisado-4k.png'))
QTimer.singleShot(7600, high_resolution)

def check_auto_close():
    if root.property('visible') and time.monotonic() - started < 12:
        QTimer.singleShot(150, check_auto_close)
        return
    if root.property('visible'):
        failures.append('Retorno automático não funcionou')
    else:
        print('Retorno automático após 9 segundos validado.', flush=True)
    app.quit()
QTimer.singleShot(9500, check_auto_close)
app.exec()

if failures:
    raise SystemExit('; '.join(failures))
if frames:
    assert frames[5].tobytes() != frames[-1].tobytes(), 'Animação estática'
    palette = frames[35].quantize(colors=256)
    quantized = [frame.quantize(palette=palette, dither=Image.Dither.NONE) for frame in frames]
    target = base / 'alerta-revisado.gif'
    quantized[0].save(str(target), save_all=True, append_images=quantized[1:], duration=100, loop=0, optimize=False)
    print(target, flush=True)
