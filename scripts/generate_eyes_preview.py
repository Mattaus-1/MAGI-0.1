"""Record the real login eyes, with a close crop and the original timing."""
import os
os.environ['QT_QPA_PLATFORM']='offscreen'
os.environ['QT_QUICK_BACKEND']='software'
from pathlib import Path
import uuid
from PyQt6.QtCore import QAbstractListModel,QModelIndex,QObject,QTimer,QUrl,Qt,pyqtProperty,pyqtSignal
from PyQt6.QtGui import QGuiApplication,QImage
from PyQt6.QtQuick import QQuickView
from PyQt6.QtTest import QTest
from PIL import Image
class Users(QAbstractListModel):
    def rowCount(self,parent=QModelIndex()):return 1
    def roleNames(self):return {257:b'name'}
    def data(self,index,role):return 'magi-demo' if role==257 else None
    @pyqtProperty(str,constant=True)
    def lastUser(self):return 'magi-demo'
class Sessions(QAbstractListModel):
    def rowCount(self,parent=QModelIndex()):return 1
    def roleNames(self):return {257:b'name',258:b'file'}
    def data(self,index,role):return {257:'Hyprland',258:'hyprland.desktop'}.get(role)
    @pyqtProperty(int,constant=True)
    def lastIndex(self):return 0
class Greeter(QObject):
    loginFailed=pyqtSignal();loginSucceeded=pyqtSignal()
app=QGuiApplication([]);view=QQuickView()
view.setResizeMode(QQuickView.ResizeMode.SizeRootObjectToView);view.resize(1920,1080)
models={'userModel':Users(),'sessionModel':Sessions(),'sddm':Greeter()}
for key,value in models.items():view.rootContext().setContextProperty(key,value)
view.rootContext().setContextProperty('magiSyncChannel','eyes-preview-'+uuid.uuid4().hex)
base=Path(__file__).resolve().parents[1]
view.rootContext().setContextProperty('magiProceduralOpening', True)
view.setSource(QUrl.fromLocalFile(str(base/'theme/Main.qml')))
assert view.status()!=QQuickView.Status.Error
view.show()
frames=[];gazes=[];glitches=[];regions=set()
def capture():
    shot=view.grabWindow().copy(620,242,680,550).convertToFormat(QImage.Format.Format_RGBA8888)
    bits=shot.bits();bits.setsize(shot.sizeInBytes())
    frames.append(Image.frombytes('RGBA',(shot.width(),shot.height()),bytes(bits),'raw','RGBA',shot.bytesPerLine()).convert('RGB'))
    emblem=view.rootObject().findChild(QObject,'seeleEmblem')
    gazes.append(emblem.property('gaze'))
    glitches.append(emblem.property('glitchStep'))
    if emblem.property('glitchStep') > 0:
        regions.add(emblem.property('glitchRegion'))
def start():
    QTest.keyClick(view,Qt.Key.Key_Space)
    for index in range(92):QTimer.singleShot(550+index*100,capture)
    QTimer.singleShot(9900,app.quit)
QTimer.singleShot(250,start)
app.exec()
assert len(frames)==92
assert any(value>0 for value in glitches) and 0 in glitches,'Glitch not captured'
assert len(regions)>=2,'Distinct glitch regions not captured'
assert min(gazes)<-.9 and max(gazes)>.9,'Incomplete eye movement cycle'
# Enlarged from the actual UI crop; retain real animation duration and geometry.
frames=[frame.resize((1088,880),Image.Resampling.LANCZOS) for frame in frames]
palette=frames[0].quantize(colors=256)
frames=[frame.quantize(palette=palette,dither=Image.Dither.NONE) for frame in frames]
target=base/'docs/images/seele-olhos-animados.gif'
frames[0].save(target,save_all=True,append_images=frames[1:],duration=100,loop=0,optimize=True,disposal=1)
print('PASSOU: pupilas e glitch local, regiões distintas:',len(regions),'; velocidade original.')
print(target)
