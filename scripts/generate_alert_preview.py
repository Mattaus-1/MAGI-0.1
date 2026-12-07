import os
os.environ['QT_QPA_PLATFORM']='offscreen'
os.environ['QT_QUICK_BACKEND']='software'
from pathlib import Path
import sys
from PyQt6.QtCore import QTimer, QUrl, QMetaObject, QBuffer, QIODevice, Qt
from PyQt6.QtGui import QGuiApplication
from PyQt6.QtQuick import QQuickView

app=QGuiApplication([])
view=QQuickView()
view.setResizeMode(QQuickView.ResizeMode.SizeRootObjectToView)
view.resize(1920,1080)
repository=Path(__file__).resolve().parents[1]
base=repository/'docs/images'
base.mkdir(parents=True,exist_ok=True)
view.setSource(QUrl.fromLocalFile(str(repository/'theme/components/EmergencyOverlay.qml')))
assert view.status()!=QQuickView.Status.Error
view.show()
root=view.rootObject()
QMetaObject.invokeMethod(root,'show')
frames=[]
def capture(name):
    assert view.grabWindow().save(str(base/name))
    print(base/name,flush=True)
QTimer.singleShot(1800,lambda:capture('alerta-revisado-bloqueado.png'))
QTimer.singleShot(5800,lambda:capture('alerta-revisado-liberado.png'))
if '--gif' in sys.argv:
    from PIL import Image
    import io
    def frame():
        buffer=QBuffer(); buffer.open(QIODevice.OpenModeFlag.WriteOnly)
        view.grabWindow().scaledToWidth(1280,Qt.TransformationMode.SmoothTransformation).save(buffer,'PNG')
        frames.append(Image.open(io.BytesIO(bytes(buffer.data()))).convert('RGB'))
    for i in range(66): QTimer.singleShot(350+i*100,frame)
    def gif():
        assert frames[5].tobytes()!=frames[-1].tobytes()
        palette=frames[35].quantize(colors=256)
        quantized=[frame.quantize(palette=palette,dither=Image.Dither.NONE) for frame in frames]
        quantized[0].save(str(base/'alerta-revisado.gif'),save_all=True,append_images=quantized[1:],duration=100,loop=0,optimize=False)
        print(base/'alerta-revisado.gif',flush=True)
    QTimer.singleShot(7200,gif)
def high_resolution():
    view.resize(3840,2160)
    QTimer.singleShot(350,lambda:capture('alerta-revisado-4k.png'))
QTimer.singleShot(7600,high_resolution)
def check_auto_close():
    assert not root.property('visible'),'Retorno automático não funcionou'
    print('Retorno automático após 9 segundos validado.',flush=True)
QTimer.singleShot(9600,check_auto_close)
QTimer.singleShot(9800,app.quit)
app.exec()
