"""Required-service failure must never become a successful 100% startup."""
import os
os.environ["QT_QPA_PLATFORM"]="offscreen"
os.environ["QT_QUICK_BACKEND"]="software"
import importlib.util
import io
from pathlib import Path
from unittest.mock import patch
import unittest

base=Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location('magi_loader',base/'extras/session-loader/loader.py')
loader=importlib.util.module_from_spec(spec); spec.loader.exec_module(loader)
class Signal:
    def __init__(self): self.calls=[]
    def emit(self,*args): self.calls.append(args)
class Events:
    def __init__(self): self.progress=Signal();self.done=Signal();self.failed=Signal()
class Readiness(unittest.TestCase):
    def test_bar_cover_only_restores_bars_it_lowered(self):
        cover=loader.BarCover()
        with patch.object(cover,'surfaces',return_value=[(2,101),(2,101),(1,202)]), \
             patch.object(cover,'identity',return_value='start-A'), \
             patch.object(loader.os,'kill') as kill:
            cover.hide_visible()
            cover.hide_visible()
            kill.assert_called_once_with(101,loader.signal.SIGUSR1)
        with patch.object(cover,'surfaces',return_value=[(1,101),(1,202)]), \
             patch.object(cover,'identity',return_value='start-A'), \
             patch.object(loader.os,'kill') as kill:
            cover.restore()
            cover.restore()
            kill.assert_called_once_with(101,loader.signal.SIGUSR1)

    def test_bar_cover_restores_when_layer_stays_top(self):
        cover=loader.BarCover();cover.lowered={101:'start-A'}
        with patch.object(cover,'surfaces',return_value=[(2,101)]), \
             patch.object(cover,'identity',return_value='start-A'), \
             patch.object(loader.os,'kill') as kill:
            cover.restore()
            cover.restore()
            kill.assert_called_once_with(101,loader.signal.SIGUSR1)

    def test_bar_cover_does_not_toggle_reused_or_missing_pid(self):
        for identity in ('start-B',None):
            cover=loader.BarCover();cover.lowered={101:'start-A'}
            with patch.object(cover,'identity',return_value=identity), \
                 patch.object(loader.os,'kill') as kill:
                cover.restore()
                kill.assert_not_called()

    def exercise(self, failed=None):
        events=Events(); startup=loader.Startup(events,io.StringIO())
        with patch.object(startup,'run'), patch.object(startup,'spawn'), \
             patch.object(startup,'prepare_wallpaper',return_value=True), \
             patch.object(startup,'bar_ready',return_value=failed!='bar'), \
             patch.object(startup,'portal_ready',return_value=True), \
             patch.object(startup,'terminal_ready',return_value=True), \
             patch.object(startup,'xwayland_ready',return_value=True), \
             patch.object(startup,'chrome_ready',return_value=failed!='chrome'), \
             patch.object(startup,'running',return_value=True), \
             patch.object(startup,'wait',side_effect=lambda check,seconds:check()):
            startup.initialize()
        return events
    def test_success_waits_for_all_components(self):
        events=self.exercise()
        self.assertEqual(len(events.done.calls),1)
        self.assertFalse(events.failed.calls)
        self.assertEqual(events.progress.calls[-1][1],1.0)
        self.assertEqual(len([v for _,v in events.progress.calls if v==1]),1)
    def test_chrome_failure_is_not_success(self):
        events=self.exercise('chrome')
        self.assertFalse(events.done.calls)
        self.assertIn('CHROME',events.failed.calls[0][0])
        self.assertTrue(all(v<1 for _,v in events.progress.calls))
    def test_missing_bar_is_not_success(self):
        events=self.exercise('bar')
        self.assertFalse(events.done.calls)
        self.assertIn('BARRA',events.failed.calls[0][0])
    def test_visual_failure_does_not_complete(self):
        from PyQt6.QtCore import QUrl
        from PyQt6.QtGui import QGuiApplication
        from PyQt6.QtQuick import QQuickView
        from PyQt6.QtTest import QTest
        app=QGuiApplication.instance() or QGuiApplication([])
        view=QQuickView(); view.resize(1280,720)
        view.setResizeMode(QQuickView.ResizeMode.SizeRootObjectToView)
        view.setSource(QUrl.fromLocalFile(str(base/'extras/session-loader/Loader.qml')))
        self.assertNotEqual(view.status(),QQuickView.Status.Error)
        root=view.rootObject(); finished=[]
        root.recoveryFinished.connect(lambda:finished.append(True))
        root.setProperty('minimumDuration',2450)
        root.setProperty('failureText','CHROME PENDENTE')
        root.setProperty('progress',1.0)
        view.show(); QTest.qWait(2600)
        self.assertEqual(root.property('percent'),99)
        self.assertFalse(finished)
        root.setProperty('failureText','')
        QTest.qWait(400)
        self.assertEqual(root.property('percent'),100)
        self.assertFalse(finished,'Restored blue state must remain visible before completion')
        QTest.qWait(1200)
        self.assertEqual(len(finished),1)
        view.close()

    def test_shared_visual_is_identical(self):
        session=(base/'extras/session-loader/Loader.qml').read_text()
        greeter=(base/'theme/components/SessionRecovery.qml').read_text()
        self.assertEqual(session.replace('fontBase: "fonts/"','fontBase: "../assets/fonts/"'),greeter)
        self.assertEqual((base/'extras/session-loader/InvasionCircuit.js').read_bytes(),
                         (base/'theme/components/InvasionCircuit.js').read_bytes())

    def test_balthasar_corrupts_to_99_then_fragments_into_blue(self):
        from PyQt6.QtCore import QObject, QMetaObject, QUrl
        from PyQt6.QtGui import QGuiApplication
        from PyQt6.QtQuick import QQuickView
        from PyQt6.QtTest import QTest
        app=QGuiApplication.instance() or QGuiApplication([])
        view=QQuickView();view.resize(1280,820)
        view.setResizeMode(QQuickView.ResizeMode.SizeRootObjectToView)
        view.setSource(QUrl.fromLocalFile(str(base/'extras/session-loader/Loader.qml')))
        self.assertNotEqual(view.status(),QQuickView.Status.Error)
        root=view.rootObject();view.show()
        for obj in root.findChildren(QObject):
            if obj.metaObject().className()=='QQmlTimer':obj.setProperty('running',False)
        canvas=next(obj for obj in root.findChildren(QObject) if 'CanvasItem' in obj.metaObject().className())
        root.setProperty('progress',.45)
        finished=[];root.recoveryFinished.connect(lambda:finished.append(True))
        def red_pixels(ms):
            root.setProperty('elapsed',ms)
            QMetaObject.invokeMethod(canvas,'requestPaint')
            app.processEvents();QTest.qWait(40)
            shot=view.grabWindow()
            pixels=[shot.pixelColor(x,y) for x in range(480,800,4) for y in range(180,360,4)]
            return sum(c.red()>120 and c.red()>c.blue()*2 for c in pixels)
        red_pixels(300.)
        self.assertEqual(root.property('percent'),1)
        shot=view.grabWindow()
        left=shot.pixelColor(500,200)
        self.assertGreater(left.blue(),left.red(),'Left side must remain intact initially')
        right_core=[shot.pixelColor(x,y) for x in range(920,1170,4) for y in range(380,540,4)]
        self.assertGreater(sum(c.red()>120 and c.red()>c.blue()*2 for c in right_core),10,'Invasion must begin in the right-hand MELCHIOR core')
        self.assertGreater(shot.pixelColor(200,450).blue(),150,'CASPER must retain its original position')
        infected=red_pixels(3000.)
        self.assertEqual(root.property('balthasarCorruption'),99)
        self.assertEqual(root.property('balthasarPurge'),0)
        self.assertEqual(root.property('percent'),1)
        self.assertTrue(root.property('corruptionStage'))
        self.assertGreater(infected,2000)
        shot=view.grabWindow()
        blue=0
        for row in range(27):
            for col in range(72):
                color=shot.pixelColor(70+col*16+8,165+row*16+6)
                if 90<=color.red()<=130 and color.blue()>170 and color.green()>140:blue+=1
        self.assertEqual(blue,1,'Exactly one intact blue circuit cell must survive at 99%')
        survivor=shot.pixelColor(108,582)
        self.assertGreater(survivor.blue(),survivor.red(),'The surviving cell must be in the bottom-left final row of CASPER')
        old_survivor=shot.pixelColor(478,221)
        self.assertGreater(old_survivor.red(),old_survivor.blue()*2,'BALTHASAR must be fully infected')
        reset=red_pixels(3280.)
        self.assertEqual(root.property('percent'),1)
        self.assertFalse(root.property('corruptionStage'))
        self.assertGreater(reset,infected*.95)  # Phase captions change, but the red core must stay intact.
        red_pixels(3420.)
        shot=view.grabWindow()
        def blue_cells(first_col,last_col,first_row,last_row):
            count=0
            for row in range(first_row,last_row+1):
                for col in range(first_col,last_col+1):
                    color=shot.pixelColor(70+col*16+8,165+row*16+6)
                    if 90<=color.red()<=130 and color.blue()>170 and color.green()>140:count+=1
            return count
        self.assertGreater(blue_cells(2,26,11,26),1,'Recovery must grow outward from the CASPER survivor')
        self.assertEqual(blue_cells(24,46,0,17),0,'BALTHASAR must not recover before the CASPER wave reaches it')
        self.assertEqual(blue_cells(45,69,11,26),0,'MELCHIOR must not recover independently')
        fragmenting=red_pixels(3900.)
        self.assertTrue(root.property('balthasarPurging'))
        self.assertLess(fragmenting,infected)
        restored=red_pixels(3960.)
        self.assertTrue(root.property('balthasarRestored'))
        self.assertEqual(restored,0)
        self.assertLess(root.property('percent'),100)
        self.assertFalse(finished,'Visual restoration must not bypass readiness')
        view.close()

if __name__=='__main__':unittest.main()
