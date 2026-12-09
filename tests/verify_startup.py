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

    def test_bar_cover_does_not_toggle_already_restored_or_reused_pid(self):
        for surfaces,identity in [([(2,101)],'start-A'), ([(1,101)],'start-B'), ([],None)]:
            cover=loader.BarCover();cover.lowered={101:'start-A'}
            with patch.object(cover,'surfaces',return_value=surfaces), \
                 patch.object(cover,'identity',return_value=identity), \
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
        self.assertEqual(root.property('percent'),94)
        self.assertFalse(finished)
        root.setProperty('failureText','')
        QTest.qWait(700)
        self.assertEqual(root.property('percent'),100)
        self.assertEqual(len(finished),1)
        view.close()

    def test_shared_visual_is_identical(self):
        session=(base/'extras/session-loader/Loader.qml').read_text()
        greeter=(base/'theme/components/SessionRecovery.qml').read_text()
        self.assertEqual(session.replace('fontBase: "fonts/"','fontBase: "../assets/fonts/"'),greeter)

if __name__=='__main__':unittest.main()
