"""The energy scene must reach its ceiling and turn red before scene two."""
import os
os.environ['QT_QPA_PLATFORM']='offscreen'
os.environ['QT_QUICK_BACKEND']='software'
from pathlib import Path
from PyQt6.QtCore import QObject, QMetaObject, QUrl
from PyQt6.QtGui import QGuiApplication
from PyQt6.QtQuick import QQuickView
from PyQt6.QtTest import QTest

app=QGuiApplication([])
view=QQuickView();view.resize(1440,1080)
view.setResizeMode(QQuickView.ResizeMode.SizeRootObjectToView)
view.setSource(QUrl.fromLocalFile(str(Path(__file__).resolve().parents[1]/'theme/components/ProceduralOpening.qml')))
assert view.status()!=QQuickView.Status.Error
view.show();root=view.rootObject()
for obj in root.findChildren(QObject):
    if obj.metaObject().className()=='QQmlTimer':obj.setProperty('running',False)
canvas=next(obj for obj in root.findChildren(QObject) if 'CanvasItem' in obj.metaObject().className())
def capture(ms):
    root.setProperty('elapsed',float(ms))
    root.setProperty('traceTick',ms//33)
    root.setProperty('fieldPhase',ms*.0027)
    QMetaObject.invokeMethod(canvas,'requestPaint')
    app.processEvents();QTest.qWait(30)
    return view.grabWindow()
early=capture(600)
assert 0<root.property('energyLevel')<.3
assert root.property('energyCritical')==0
late=capture(2700)
assert root.property('energyLevel')==1
assert root.property('energyCritical')==1
assert not root.property('fieldMode')
samples=[late.pixelColor(x,y) for x in range(40,1000,8) for y in range(180,340,8)]
red=sum(c.red()>140 and c.red()>c.green()*2 and c.green()<90 for c in samples)
assert red/len(samples)>.65, 'Red bars did not reach the upper scale'
assert early!=late
capture(2900)
assert root.property('fieldMode'), 'Second scene did not start at the existing cut'
view.close()
print('PASS: rising energy, full upper limit, red hold and unchanged scene-two timing.')
