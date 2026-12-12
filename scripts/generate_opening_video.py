"""Offline, fixed-step QML recording; capture cost never changes playback timing."""
import os
os.environ['QT_QPA_PLATFORM']='offscreen'
os.environ['QT_QUICK_BACKEND']='software'
from pathlib import Path
import subprocess,uuid,hashlib,argparse
parser=argparse.ArgumentParser()
parser.add_argument("--asset",action="store_true")
args=parser.parse_args()
fps=30 if args.asset else 25
video_width=1440 if args.asset else 1008
video_height=1080 if args.asset else 567
from PyQt6.QtCore import QAbstractListModel,QModelIndex,QObject,QUrl,QMetaObject,pyqtProperty,pyqtSignal
from PyQt6.QtGui import QGuiApplication,QImage
from PyQt6.QtQuick import QQuickView
from PyQt6.QtTest import QTest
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
base=Path(__file__).resolve().parents[1]
app=QGuiApplication([]);view=QQuickView()
view.setResizeMode(QQuickView.ResizeMode.SizeRootObjectToView);view.resize(1440 if args.asset else 1920,1080)
models={'userModel':Users(),'sessionModel':Sessions(),'sddm':Greeter()}
for key,value in models.items():view.rootContext().setContextProperty(key,value)
view.rootContext().setContextProperty('magiSyncChannel','offline-'+uuid.uuid4().hex)
view.rootContext().setContextProperty('magiProceduralOpening',True)
view.setSource(QUrl.fromLocalFile(str(base/('theme/components/ProceduralOpening.qml' if args.asset else 'theme/Main.qml'))))
assert view.status()!=QQuickView.Status.Error
view.show();QTest.qWait(150)
splash=view.rootObject() if args.asset else view.rootObject().findChild(QObject,'proceduralOpening')
clock=next(obj for obj in splash.findChildren(QObject) if obj.metaObject().className()=='QQmlTimer' and obj.property('interval')==33)
clock.setProperty('running',False)
canvas=next(obj for obj in splash.findChildren(QObject) if 'CanvasItem' in obj.metaObject().className())
target=base/('theme/assets/opening/magi-opening.mp4' if args.asset else 'docs/images/abertura-fluida.mp4')
target.parent.mkdir(parents=True,exist_ok=True)
process=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pixel_format','rgb24',
    '-video_size',f'{video_width}x{video_height}','-framerate',str(fps),'-i','pipe:0','-vf',f'pad={video_width}:{video_height+(video_height%2)}:0:0',
    '-c:v','libx264','-threads','2','-preset','fast','-crf','17','-pix_fmt','yuv420p',
    '-movflags','+faststart','-an',str(target)],stdin=subprocess.PIPE,stderr=subprocess.PIPE)
hashes=[]
poster=None
try:
    for frame_index in range(round(6.4*fps)):
        elapsed=frame_index*1000/fps
        splash.setProperty('elapsed',float(elapsed))
        splash.setProperty('fieldPhase',elapsed*.0027)
        splash.setProperty('traceTick',int(elapsed//33))
        QMetaObject.invokeMethod(canvas,'requestPaint')
        app.processEvents();QTest.qWait(16)
        shot=view.grabWindow().scaledToWidth(video_width).convertToFormat(QImage.Format.Format_RGB888)
        if args.asset and frame_index==0: poster=shot.copy()
        assert shot.bytesPerLine()==video_width*3
        bits=shot.bits();bits.setsize(shot.sizeInBytes());pixels=bytes(bits)
        hashes.append(hashlib.sha256(pixels).digest())
        process.stdin.write(pixels)
    process.stdin.close()
    error=process.stderr.read().decode()
    assert process.wait(timeout=30)==0,error
    # The saturated red energy card intentionally holds for the final 450 ms.
    allowed_hold=round(.45*fps)+3
    assert len(set(hashes))>=len(hashes)-allowed_hold,'Unexpected duplicate frames outside the critical hold'
    if poster is not None:
        assert poster.save(str(target.with_name('poster.jpg')), 'JPG', 95)
    print('PASSOU:',len(hashes),'quadros,',fps,'fps, 6,4 segundos,',len(set(hashes)),'quadros distintos.')
    print(target)
finally:
    if process.poll() is None:process.terminate()
    view.close()
