import os
os.environ['QT_QPA_PLATFORM']='offscreen'
os.environ['QT_QUICK_BACKEND']='software'
from pathlib import Path
import tempfile
import sys
from PyQt6.QtCore import QObject, QAbstractListModel, QModelIndex, QTimer, QUrl, Qt, QPointF, pyqtProperty, pyqtSignal, pyqtSlot
from PyQt6.QtGui import QGuiApplication
from PyQt6.QtQuick import QQuickView
from PyQt6.QtTest import QTest

class Users(QAbstractListModel):
    def rowCount(self, parent=QModelIndex()): return 2
    def roleNames(self): return {257:b'name',258:b'realName'}
    def data(self,index,role): return [('magi-demo','Demo'),('guest','Guest')][index.row()][{257:0,258:1}[role]] if role in (257,258) else None
    @pyqtProperty(str,constant=True)
    def lastUser(self): return 'magi-demo'
class Sessions(QAbstractListModel):
    entries=[('GNOME','gnome.desktop'),('Hyprland (uwsm-managed)','hyprland-uwsm.desktop'),('Hyprland','hyprland.desktop')]
    def rowCount(self,parent=QModelIndex()): return len(self.entries)
    def roleNames(self): return {257:b'name',258:b'file'}
    def data(self,index,role): return self.entries[index.row()][{257:0,258:1}[role]] if role in (257,258) else None
    @pyqtProperty(int,constant=True)
    def lastIndex(self): return 0
class Greeter(QObject):
    loginFailed=pyqtSignal()
    loginSucceeded=pyqtSignal()
    def __init__(self): super().__init__(); self.attempts=[]
    @pyqtSlot(str,str,int)
    def login(self,user,password,session): self.attempts.append((user,password,session))
app=QGuiApplication([])
view=QQuickView()
users,sessions,greeter=Users(),Sessions(),Greeter()
for name,value in [('userModel',users),('sessionModel',sessions),('sddm',greeter)]: view.rootContext().setContextProperty(name,value)
view.setResizeMode(QQuickView.ResizeMode.SizeRootObjectToView)
view.resize(1920,1080)
view.rootContext().setContextProperty('magiSyncChannel', 'isolated-'+__import__('uuid').uuid4().hex)
view.rootContext().setContextProperty('magiProceduralOpening', True)
view.setSource(QUrl.fromLocalFile(str(Path(__file__).resolve().parents[1]/'theme/Main.qml')))
assert view.status()!=QQuickView.Status.Error
view.show()
root=view.rootObject()
failed=[]
output_context=tempfile.TemporaryDirectory(prefix="magi-tests-")
output_dir=Path(output_context.name)
def lookup(name):
    result=root.findChild(QObject,name)
    if result is not None: return result
    pending=[view.contentItem()]
    while pending:
        item=pending.pop()
        if item.objectName()==name: return item
        pending.extend(item.childItems())
    return None
def find(name):
    result=lookup(name)
    assert result is not None,name
    return result
def until(check, timeout=3000):
    elapsed=0
    while not check() and elapsed<timeout: QTest.qWait(25); elapsed+=25
    assert check(),'Condição não atendida no tempo esperado'
def click(item):
    point=item.mapToScene(QPointF(item.width()/2,item.height()/2)).toPoint()
    QTest.mouseClick(view,Qt.MouseButton.LeftButton,pos=point)
    QTest.qWait(80)
def checks():
    try:
        assert root.property('sessionIdx')==2
        assert root.property('selectedSessionName')=='HYPRLAND'
        assert root.property('selectedName')=='magi-demo'
        assert root.findChild(QObject,'emergencyOverlay') is None,'Alerta instanciado antes de ser necessário'
        QTest.keyClick(view,Qt.Key.Key_Space)
        until(lambda:not find('openingSplash').property('visible'))
        ticks=find('openingSplash').property('traceTick')
        angle=find('openingSplash').property('fieldPhase')
        QTest.qWait(250)
        assert find('openingSplash').property('traceTick')==ticks
        assert find('openingSplash').property('fieldPhase')==angle
        assert lookup('userBadge0') is None
        assert lookup('authenticateButton') is None
        assert find('passwordLabel').property('text')=='PASSWORD'
        pw=find('passwordField')
        pw.forceActiveFocus()
        QTest.keyClick(view,Qt.Key.Key_Return)
        assert not greeter.attempts
        assert root.property('authMessage')=='DIGITE SUA SENHA PARA CONTINUAR'
        click(find('sessionButton'))
        until(lambda:find('sessionPopup').property('opened'))
        until(lambda:lookup('sessionEntry0') is not None)
        click(find('sessionEntry0'))
        assert root.property('sessionIdx')==0
        assert root.property('selectedSessionName')=='GNOME'
        click(find('sessionButton'))
        until(lambda:find('sessionPopup').property('opened'))
        click(find('sessionEntry2'))
        assert root.property('sessionIdx')==2
        pw.setProperty('text','synthetic-test-password')
        pw.forceActiveFocus()
        QTest.keyClick(view,Qt.Key.Key_Return)
        assert len(greeter.attempts)==1
        assert greeter.attempts[0][0]=='magi-demo' and greeter.attempts[0][2]==2
        assert root.property('authBusy')
        assert find('authenticationRecovery').property('progress') < 1
        assert not find('authenticationRecovery').property('allowSkip')
        assert not pw.property('enabled')
        QTest.keyClick(view,Qt.Key.Key_Return)
        assert len(greeter.attempts)==1,'Autenticação duplicada'
        greeter.loginFailed.emit()
        until(lambda:find('emergencyOverlay').property('visible'))
        assert not root.property('authBusy')
        until(lambda: lookup('authenticationRecovery') is None)
        assert pw.property('text')==''
        overlay=find('emergencyOverlay')
        assert find('emergencyPrimaryError').property('text')=='ERROR'
        assert find('emergencyDangerText').property('text')=='DANGER'
        assert overlay.property('dangerPhase')
        until(lambda:not overlay.property('dangerPhase'),timeout=2000)
        assert find('emergencyPrimaryError').property('visible')
        until(lambda:overlay.property('dangerPhase'),timeout=2000)
        assert overlay.property('locked')
        for key in (Qt.Key.Key_Return, Qt.Key.Key_Tab, Qt.Key.Key_Escape):
            QTest.keyClick(view,key)
            assert overlay.property('visible') and overlay.property('locked')
        QTest.keyClick(view,Qt.Key.Key_Escape)
        QTest.mouseClick(view,Qt.MouseButton.LeftButton,pos=QPointF(960,540).toPoint())
        QTest.qWait(150)
        assert overlay.property('visible') and overlay.property('locked'),'Alerta dispensado durante bloqueio'
        until(lambda:not overlay.property('locked'),timeout=6000)
        QTest.keyClick(view,Qt.Key.Key_Escape)
        until(lambda:lookup('emergencyOverlay') is None or not lookup('emergencyOverlay').property('visible'))
        QTest.qWait(200)
        assert lookup('emergencyOverlay') is None,'Cache do alerta não liberado após fechar'
        assert pw.property('activeFocus')
        pw.setProperty('text','second-synthetic-password')
        QTest.keyClick(view,Qt.Key.Key_Return)
        assert len(greeter.attempts)==2
        greeter.loginSucceeded.emit()
        assert pw.property('text')==''
        assert root.property('authMessage')=='ACESSO AUTORIZADO'
        # Clear the transient success stamp before layout captures.
        QTest.qWait(1900)
        root.setProperty('authBusy',False)
        root.setProperty('authMessage','AGUARDANDO AUTENTICAÇÃO')
        for width,height in [(1280,720),(1920,1080),(3840,2160)]:
            view.resize(width,height)
            QTest.qWait(180)
            card=find('loginCard')
            point=card.mapToScene(QPointF(0,0))
            assert point.x()>=0 and point.y()>0
            assert point.x()+card.width()<=width
            assert point.y()+card.height()<height-46*root.property('sf')
            name=f'login-revisado-{width}x{height}.png'
            assert view.grabWindow().save(str(output_dir/name))
        print('PASSOU: conta automática, login mínimo, sessões reais, Enter, senha vazia, login único, falha/retorno, sucesso, animações pausadas e layout 720p/1080p/4K.',flush=True)
    except Exception as error:
        import traceback
        traceback.print_exc()
        failed.append(str(error))
    finally: app.quit()
QTimer.singleShot(1000,checks)
app.exec()
output_context.cleanup()
raise SystemExit(bool(failed))
