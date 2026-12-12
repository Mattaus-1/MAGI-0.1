"""Exercise automatic opening completion, optional looping, and decoder cleanup."""
import os
import sys
if '--display' in sys.argv:
    os.environ['QT_QPA_PLATFORM'] = 'xcb'
    os.environ.pop('QT_QUICK_BACKEND', None)
else:
    os.environ['QT_QPA_PLATFORM'] = 'offscreen'
    os.environ['QT_QUICK_BACKEND'] = 'software'
from pathlib import Path
from PyQt6.QtCore import QMetaObject, QUrl, Qt
from PyQt6.QtGui import QGuiApplication
from PyQt6.QtQuick import QQuickView
from PyQt6.QtTest import QTest

app = QGuiApplication([])
view = QQuickView()
view.setResizeMode(QQuickView.ResizeMode.SizeRootObjectToView)
view.resize(640, 480)
view.rootContext().setContextProperty('magiOpeningAutoAdvance', '--loop' not in sys.argv)
if '--fallback' in sys.argv:
    view.rootContext().setContextProperty('magiProceduralOpening', True)
view.setSource(QUrl.fromLocalFile(str(Path(__file__).resolve().parents[1] / 'theme/components/SplashCard.qml')))
assert view.status() != QQuickView.Status.Error
view.show()
root = view.rootObject()
fallback = '--fallback' in sys.argv
advances=[]
def advance():
    advances.append(True)
    QMetaObject.invokeMethod(root, 'dismiss', Qt.ConnectionType.DirectConnection)
root.advanceRequested.connect(advance)
for _ in range(200):
    if root.property('useFallback') if fallback else root.property('mediaReady'):
        break
    QTest.qWait(25)
assert root.property('useFallback') if fallback else root.property('mediaReady')
if not fallback:
    QTest.qWait(800)
    image = view.grabWindow()
    assert any(image.pixelColor(x, y).green() > 80 for x in range(0, 640, 3) for y in range(0, 480, 3)), 'Video output is black'
if '--loop' in sys.argv:
    serial=root.property('mediaFrameSerial')
    QTest.qWait(7200)
    if not fallback: assert root.property('mediaFrameSerial')-serial>180
    assert not advances
    QMetaObject.invokeMethod(root,'dismiss',Qt.ConnectionType.DirectConnection)
else:
    for _ in range(360):
        if not root.property('visible'):break
        QTest.qWait(25)
    assert advances==[True], 'Opening must request exactly one automatic transition'
QTest.qWait(700)
assert not root.property('visible')
assert not root.property('usingVideo')
serial = root.property('mediaFrameSerial')
QTest.qWait(250)
assert root.property('mediaFrameSerial') == serial == 0, 'Hidden decoder was not released'
view.close()
print('PASS: automatic opening completion and decoder cleanup' if '--loop' not in sys.argv else 'PASS: explicit benchmark loop and decoder cleanup')
