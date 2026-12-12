"""Export deterministic DANGER/ERROR cards from the real QML component."""
import os
os.environ['QT_QPA_PLATFORM'] = 'offscreen'
os.environ.setdefault('QT_QUICK_BACKEND', 'software')
from pathlib import Path
import sys
from PyQt6.QtCore import QObject, QUrl, QMetaObject, Qt
from PyQt6.QtGui import QGuiApplication, QImage
from PyQt6.QtQuick import QQuickView
from PyQt6.QtTest import QTest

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
# Advance scene time explicitly: export speed must not alter the animation or
# let the real nine-second timeout hide the card on a busy machine.
for timer in root.findChildren(QObject):
    if timer.metaObject().className() == 'QQmlTimer':
        timer.setProperty('running', False)

def frame_at(milliseconds):
    root.setProperty('elapsedMs', milliseconds)
    app.processEvents()
    QTest.qWait(20)
    image = view.grabWindow()
    assert not image.isNull() and image.pixelColor(20, 20).red() > 100
    assert image.pixelColor(20, 20).green() < 60, 'Blank/hidden alert'
    return image

for milliseconds, name in [(1800, 'alerta-revisado-bloqueado.png'), (5800, 'alerta-revisado-liberado.png')]:
    assert frame_at(milliseconds).save(str(base / name))
    print(base / name, flush=True)
if '--gif' in sys.argv:
    from PIL import Image
    frames = []
    for milliseconds in range(0, 5200, 100):
        image = frame_at(milliseconds).scaledToWidth(960, Qt.TransformationMode.SmoothTransformation).convertToFormat(QImage.Format.Format_RGBA8888)
        frames.append(Image.frombytes('RGBA', (image.width(), image.height()), image.bits().asstring(image.sizeInBytes()), 'raw', 'RGBA', image.bytesPerLine()).convert('RGB'))
    assert frames[5].tobytes() != frames[18].tobytes(), 'Cards did not alternate'
    frames[0].save(str(base / 'alerta-revisado.gif'), save_all=True, append_images=frames[1:], duration=100, loop=0, optimize=False)
    print(base / 'alerta-revisado.gif', flush=True)
view.resize(3840, 2160)
assert frame_at(1800).save(str(base / 'alerta-revisado-4k.png'))
print(base / 'alerta-revisado-4k.png', flush=True)
view.close()
