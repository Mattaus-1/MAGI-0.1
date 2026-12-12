"""Fixed-step capture of the real recovery scene; encoding never changes its timing."""
import os
os.environ['QT_QPA_PLATFORM']='offscreen'
os.environ['QT_QUICK_BACKEND']='software'
from pathlib import Path
import subprocess
from PyQt6.QtCore import QObject,QMetaObject,QUrl
from PyQt6.QtGui import QGuiApplication,QImage
from PyQt6.QtQuick import QQuickView
from PyQt6.QtTest import QTest

base=Path(__file__).resolve().parents[1]
app=QGuiApplication([])
view=QQuickView();view.resize(1920,1080)
view.setResizeMode(QQuickView.ResizeMode.SizeRootObjectToView)
view.setSource(QUrl.fromLocalFile(str(base/'extras/session-loader/Loader.qml')))
assert view.status()!=QQuickView.Status.Error
view.show();root=view.rootObject()
for obj in root.findChildren(QObject):
    if obj.metaObject().className()=='QQmlTimer':obj.setProperty('running',False)
canvas=next(obj for obj in root.findChildren(QObject) if 'CanvasItem' in obj.metaObject().className())
target=base/'docs/images/carregamento-magi.mp4'
process=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pixel_format','rgb24',
    '-video_size','1920x1080','-framerate','30','-i','pipe:0',
    '-c:v','libx264','-threads','2','-preset','medium','-crf','14','-pix_fmt','yuv420p',
    '-movflags','+faststart','-an',str(target)],stdin=subprocess.PIPE,stderr=subprocess.PIPE)
try:
    for frame in range(180):
        ms=frame*1000/30
        root.setProperty('elapsed',float(ms));root.setProperty('tick',frame)
        root.setProperty('progress',1. if ms>=4200 else .65)
        root.setProperty('statusText','SESSÃO PRONTA' if ms>=4200 else 'CONECTANDO SERVIÇOS DA SESSÃO')
        # Invalidate the complete offscreen surface: the software backend can
        # otherwise omit cached nodes when capturing consecutive partial updates.
        root.setProperty('opacity',1. if frame%2 else .99999)
        QMetaObject.invokeMethod(canvas,'requestPaint');app.processEvents();QTest.qWait(16)
        shot=view.grabWindow()
        for cx,cy in [(960,270),(350,550),(1600,550)]:
            assert sum(max(shot.pixelColor(cx+dx,cy+dy).getRgb()[:3])
                       for dx in range(-8,9,4) for dy in range(-8,9,4))/25>80, 'Incomplete offscreen frame'
        if ms in (1000,1800,3000):
            assert shot.save(str(base/'docs/images'/('magi-invasao-'+str(ms)+'.png')))
        shot=shot.convertToFormat(QImage.Format.Format_RGB888)
        assert shot.bytesPerLine()==5760
        process.stdin.write(shot.bits().asstring(shot.sizeInBytes()))
    process.stdin.close()
    error=process.stderr.read().decode()
    assert process.wait(timeout=30)==0,error
    view.resize(3840,2160)
    root.setProperty('elapsed',1800.)
    QMetaObject.invokeMethod(canvas,'requestPaint');app.processEvents();QTest.qWait(80)
    assert view.grabWindow().save(str(base/'docs/images/magi-invasao-4k.png'))
    print('PASS: 180 frames, 1920x1080, 30 fps, 6 seconds. '+str(target))
finally:
    if process.poll() is None:process.terminate()
    view.close()
