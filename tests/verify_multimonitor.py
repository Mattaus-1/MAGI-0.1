"""Two independent QML engines, matching SDDM's per-monitor architecture."""
import os
os.environ['QT_QPA_PLATFORM']='offscreen'
os.environ['QT_QUICK_BACKEND']='software'
from pathlib import Path
import uuid
from PyQt6.QtCore import QAbstractListModel,QModelIndex,QObject,QUrl,Qt,pyqtProperty,pyqtSignal,pyqtSlot,QStandardPaths,QSettings
from PyQt6.QtGui import QGuiApplication
from PyQt6.QtQuick import QQuickView
from PyQt6.QtTest import QTest

class Users(QAbstractListModel):
    def rowCount(self,parent=QModelIndex()):return 1
    def roleNames(self):return {257:b'name'}
    def data(self,index,role):return 'magi-test' if role==257 else None
    @pyqtProperty(str,constant=True)
    def lastUser(self):return 'magi-test'
class Sessions(QAbstractListModel):
    def rowCount(self,parent=QModelIndex()):return 1
    def roleNames(self):return {257:b'name',258:b'file'}
    def data(self,index,role):return {257:'Hyprland',258:'hyprland.desktop'}.get(role)
    @pyqtProperty(int,constant=True)
    def lastIndex(self):return 0
class Greeter(QObject):
    loginFailed=pyqtSignal();loginSucceeded=pyqtSignal()
    def __init__(self):super().__init__();self.attempts=[]
    @pyqtSlot(str,str,int)
    def login(self,user,password,session):self.attempts.append((user,password,session))
app=QGuiApplication([])
models={'userModel':Users(),'sessionModel':Sessions(),'sddm':Greeter()}
channel='multimonitor-test-'+uuid.uuid4().hex
views=[]
for _ in range(2):
    view=QQuickView();view.resize(1280,720)
    view.setResizeMode(QQuickView.ResizeMode.SizeRootObjectToView)
    for key,value in models.items():view.rootContext().setContextProperty(key,value)
    view.rootContext().setContextProperty('magiSyncChannel',channel)
    view.rootContext().setContextProperty('magiProceduralOpening', True)
    view.setSource(QUrl.fromLocalFile(str(Path(__file__).resolve().parents[1]/'theme/Main.qml')))
    assert view.status()!=QQuickView.Status.Error
    view.show();views.append(view)
assert views[0].engine()!=views[1].engine()
def until(check):
    for _ in range(120):
        if check():return
        QTest.qWait(25)
    assert check(),'Sincronização não concluída'
def splash(view):return view.rootObject().findChild(QObject,'openingSplash')
QTest.qWait(300)
assert all(splash(v).property('visible') for v in views)
QTest.keyClick(views[1],Qt.Key.Key_Space)
until(lambda:all(not splash(v).property('visible') for v in views))
assert all(v.rootObject().findChild(QObject,'passwordField').property('text')=='' for v in views)
pw=views[0].rootObject().findChild(QObject,'passwordField')
pw.setProperty('text','SYNTHETIC-DO-NOT-PERSIST')
views[0].requestActivate();QTest.qWait(50)
pw.forceActiveFocus();QTest.keyClick(views[0],Qt.Key.Key_Return)
until(lambda:all(v.rootObject().property('authBusy') for v in views))
assert len(models['sddm'].attempts)==1
assert views[1].rootObject().findChild(QObject,'passwordField').property('text')==''
statepath=Path(QStandardPaths.writableLocation(QStandardPaths.StandardLocation.RuntimeLocation))/'projeto-magi-greeter.ini'
assert 'SYNTHETIC-DO-NOT-PERSIST' not in statepath.read_text()
models['sddm'].loginFailed.emit()
until(lambda:all(not v.rootObject().property('authBusy') for v in views))
QTest.qWait(250)
assert all(not v.rootObject().property('authBusy') for v in views),'Evento antigo reativou autenticação'
assert all(not splash(v).property('visible') for v in views)
# A fresh preview in a new engine must not inherit an old dismissal.
extra=QQuickView()
for key,value in models.items():extra.rootContext().setContextProperty(key,value)
extra.rootContext().setContextProperty('magiSyncChannel',channel)
extra.rootContext().setContextProperty('magiProceduralOpening', True)
extra.setSource(QUrl.fromLocalFile(str(Path(__file__).resolve().parents[1]/'theme/Main.qml')))
assert splash(extra).property('visible')
# Natural completion from one engine must advance both outputs without input.
from PyQt6.QtCore import QDateTime
extra.show()
auto_peer=QQuickView()
for key,value in models.items():auto_peer.rootContext().setContextProperty(key,value)
auto_peer.rootContext().setContextProperty('magiSyncChannel',channel)
auto_peer.rootContext().setContextProperty('magiProceduralOpening',True)
auto_peer.setSource(QUrl.fromLocalFile(str(Path(__file__).resolve().parents[1]/'theme/Main.qml')))
auto_peer.show();QTest.qWait(100)
assert splash(extra).property('visible') and splash(auto_peer).property('visible')
opening=extra.rootObject().findChild(QObject,'proceduralOpening')
opening.setProperty('started',float(QDateTime.currentMSecsSinceEpoch()-6420))
until(lambda:not splash(extra).property('visible') and not splash(auto_peer).property('visible'))
assert len(models['sddm'].attempts)==1, 'Automatic opening must not authenticate'
auto_peer.close()
state=QSettings(str(statepath),QSettings.Format.IniFormat)
state.remove('visual/'+channel);state.sync()
for view in views+[extra]:view.close()
print('PASSOU: tecla e conclusão automática avançam os dois monitores, sem login automático; autenticação compartilhada e senha isolada.')
