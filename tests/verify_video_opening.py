"""Exercise the shipped video loop and decoder cleanup, or the missing-module fallback."""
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
view.setSource(QUrl.fromLocalFile(str(Path(__file__).resolve().parents[1] / 'theme/components/SplashCard.qml')))
assert view.status() != QQuickView.Status.Error
view.show()
root = view.rootObject()
fallback = '--fallback' in sys.argv
for _ in range(200):
    if root.property('useFallback') if fallback else root.property('mediaReady'):
        break
    QTest.qWait(25)
assert root.property('useFallback') if fallback else root.property('mediaReady')
if not fallback:
    QTest.qWait(800)
    image = view.grabWindow()
    assert any(image.pixelColor(x, y).green() > 80 for x in range(0, 640, 3) for y in range(0, 480, 3)), 'Video output is black'
    serial = root.property('mediaFrameSerial')
    QTest.qWait(7200)
    assert root.property('mediaFrameSerial') - serial > 180, 'Video did not continue across its loop boundary'
QMetaObject.invokeMethod(root, 'dismiss', Qt.ConnectionType.DirectConnection)
QTest.qWait(700)
assert not root.property('visible')
assert not root.property('usingVideo')
serial = root.property('mediaFrameSerial')
QTest.qWait(250)
assert root.property('mediaFrameSerial') == serial == 0, 'Hidden decoder was not released'
view.close()
print('PASS: opening fallback and cleanup' if fallback else 'PASS: visible video, continuous loop and decoder cleanup')
