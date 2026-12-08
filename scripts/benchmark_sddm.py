"""Measure the actual SDDM greeter on both live outputs without ending the session."""
import argparse,json,os,re,shutil,subprocess,tempfile,time
from pathlib import Path
parser=argparse.ArgumentParser()
parser.add_argument('--label',default='baseline')
parser.add_argument('--seconds',type=int,default=24)
args=parser.parse_args()
base=Path(__file__).resolve().parents[1]
monitors=json.loads(subprocess.check_output(['hyprctl','-j','monitors'],text=True))
conf=Path.home()/'.config/hypr/hyprland.lua'
original=conf.read_bytes()
results=base/'docs/performance';results.mkdir(exist_ok=True)
reportpath=results/(args.label+'.json')
probe='''import QtQuick
import QtQuick.Window
Item {
 id: probe
 property var opening
 property string tag: "unknown"
 property double started: Date.now()
 property double lastFrame: 0
 property double lastPaint: 0
 property double lastVideo: 0
 property var videoFrames: []
 property var frames: []
 property var paints: []
 function phase() { return opening.fieldMixing > .001 ? "mix" : (opening.fieldMode ? "field" : "traces") }
 Connections {
  target: probe.opening
  ignoreUnknownSignals: true
  function onMediaFrameSerialChanged() {
   var now=Date.now()
   if(now-probe.started>2000 && probe.lastVideo>0) probe.videoFrames.push([now-probe.lastVideo,probe.phase()])
   probe.lastVideo=now
  }
 }
 function painted(cost) {
  var now=Date.now()
  if(now-started>2000 && lastPaint>0) paints.push([now-lastPaint,cost,phase()])
  lastPaint=now
 }
 Connections {
  target: probe.Window.window
  function onFrameSwapped() {
   var now=Date.now()
   if(now-probe.started>2000 && probe.lastFrame>0) probe.frames.push([now-probe.lastFrame,probe.phase()])
   probe.lastFrame=now
  }
 }
 Timer { interval: DURATION; running:true; onTriggered: console.log("MAGI_PERF "+JSON.stringify({output:probe.tag,frames:probe.frames,paints:probe.paints,videoFrames:probe.videoFrames})) }
}
'''.replace('DURATION',str(args.seconds*1000))
def percentile(values,q):
 s=sorted(values)
 return round(s[min(len(s)-1,int((len(s)-1)*q))],2) if s else None
def summarize(samples,paint=False):
 out={}
 for phase in ('all','traces','field','mix'):
  selected=[r for r in samples if phase=='all' or r[-1]==phase]
  intervals=[r[0] for r in selected]
  out[phase]={'samples':len(intervals),'fps':round(1000*len(intervals)/sum(intervals),2) if sum(intervals) else 0,'median_ms':percentile(intervals,.5),'p95_ms':percentile(intervals,.95),'max_ms':max(intervals) if intervals else None,'over_100ms':sum(v>100 for v in intervals)}
  if paint:out[phase]['js_p95_ms']=percentile([r[1] for r in selected],.95)
 return out
with tempfile.TemporaryDirectory(prefix='magi-sddm-perf-') as temp:
 temp=Path(temp);theme=temp/'theme';shutil.copytree(base/'theme',theme)
 (theme/'components/PerfProbe.qml').write_text(probe)
 main=(theme/'Main.qml').read_text().replace('import QtQuick\n','import QtQuick\nimport QtQuick.Window\n',1)
 main=main.replace('    id: root','''    id: root
    property string perfOutput: "unknown"
    PerfProbe { id: perfProbe; opening:splash; tag:root.perfOutput }
    Repeater {
        model: screenModel
        delegate: Item {
            required property string name
            Component.onCompleted: {
                root.perfOutput=name
                var output=name
                Qt.callLater(function() { root.Window.window.title="MAGI PERF / "+output })
            }
        }
    }''',1)
 main=main.replace('onAdvanceRequested: greeterSync.advanceOpening()', 'onAdvanceRequested: {}')
 main=main.replace('    function tryLogin() {', '    function tryLogin() { return;')
 main=main.replace('        id: splash','        id: splash\n        performanceProbe: perfProbe',1)
 (theme/'Main.qml').write_text(main)
 splash_path=theme/'components'/('ProceduralOpening.qml' if (theme/'components/ProceduralOpening.qml').exists() else 'SplashCard.qml')
 splash=splash_path.read_text()
 splash=splash.replace('    id: root','    id: root\n    property var performanceProbe: null',1)
 splash=splash.replace('            onPaint: {','            onPaint: {\n                var paintStarted=Date.now()',1)
 needle='            }\n        }\n        Repeater {'
 assert needle in splash
 splash=splash.replace(needle,'                if(root.performanceProbe)root.performanceProbe.painted(Date.now()-paintStarted)\n'+needle,1)
 splash_path.write_text(splash)
 if splash_path.name=='ProceduralOpening.qml':
  wrapper=(theme/'components/SplashCard.qml').read_text().replace('    id: root','    id: root\n    property var performanceProbe: null',1)
  wrapper=wrapper.replace('        onLoaded: item.advanceRequested.connect', '        onLoaded: { item.performanceProbe=root.performanceProbe; item.advanceRequested.connect').replace('function() { root.advanceRequested() })', 'function() { root.advanceRequested() }) }')
  (theme/'components/SplashCard.qml').write_text(wrapper)
 rules=['\n-- MAGI temporary performance rules']
 for m in monitors:
  rules.append('hl.window_rule({name='+json.dumps('magi-perf-'+m['name'])+',match={title='+json.dumps('^MAGI PERF / '+re.escape(m['name'])+'$')+'},monitor='+json.dumps(m['name'])+',float=true,fullscreen=true,no_initial_focus=true,opacity="1.0 1.0"})')
 process=None
 logpath=results/(args.label+'.log')
 try:
  conf.write_bytes(original+('\n'.join(rules)+'\n').encode())
  subprocess.run(['hyprctl','reload','config-only'],capture_output=True,check=True)
  env=os.environ.copy()
  for key in ('QT_QUICK_BACKEND','QT_QPA_PLATFORM','QSG_RHI_BACKEND'):env.pop(key,None)
  env.update(QT_QPA_PLATFORM='xcb',QSG_INFO='1')
  with logpath.open('w') as log:
   process=subprocess.Popen(['sddm-greeter-qt6','--test-mode','--theme',str(theme)],env=env,stdout=log,stderr=log)
   seen=[];deadline=time.monotonic()+6
   while time.monotonic()<deadline:
    clients=json.loads(subprocess.check_output(['hyprctl','-j','clients'],text=True))
    seen=[c for c in clients if c.get('title','').startswith('MAGI PERF / ')]
    if len(seen)==len(monitors):break
    if process.poll() is not None:break
    time.sleep(.1)
   # XWayland's WM can tile windows before the late QML title is applied.
   # Position only these test windows explicitly on the saved output workspaces.
   for client in seen:
    name=client['title'].split(' / ',1)[1]
    target=next(m for m in monitors if m['name']==name)
    selector='address:'+client['address']
    expressions=[
     'hl.dsp.window.float({window='+json.dumps(selector)+',action="set"})',
     'hl.dsp.window.move({window='+json.dumps(selector)+',workspace='+json.dumps(target['activeWorkspace']['name'])+',follow=false})',
     'hl.dsp.window.fullscreen({window='+json.dumps(selector)+',action="set"})']
    for expression in expressions:
     response=subprocess.run(['hyprctl','dispatch',expression],capture_output=True,text=True)
     assert 'error' not in response.stdout.lower(),response.stdout
   time.sleep(.5)
   clients=json.loads(subprocess.check_output(['hyprctl','-j','clients'],text=True))
   seen=[c for c in clients if c.get('title','').startswith('MAGI PERF / ')]
   print('Greeter windows:',[(c['title'],c['monitor'],c['size']) for c in seen],flush=True)
   assert len(seen)==len(monitors),'Expected a greeter view per output; see '+str(logpath)
   assert len({c['monitor'] for c in seen})==len(monitors),'Views did not occupy distinct outputs'
   deadline=time.monotonic()+args.seconds+5
   while time.monotonic()<deadline:
    text=logpath.read_text()
    if text.count('MAGI_PERF {')>=len(monitors):break
    if process.poll() is not None:break
    time.sleep(.5)
   process.terminate();process.wait(timeout=5)
  measurements=[]
  for line in logpath.read_text().splitlines():
   if 'MAGI_PERF {' in line:
    data=json.loads(line.split('MAGI_PERF ',1)[1])
    measurements.append({'output':data['output'],'presentation':summarize(data['frames']),'canvas_updates':summarize(data['paints'],True),'video_updates':summarize(data.get('videoFrames',[]))})
  assert len(measurements)==len(monitors),'Incomplete measurements: '+str(logpath)
  report={'label':args.label,'duration_seconds':args.seconds,'backend':'actual sddm-greeter-qt6 --test-mode / XWayland OpenGL','monitors':[{k:m[k] for k in ('name','width','height','refreshRate','scale')} for m in monitors],'results':measurements}
  reportpath.write_text(json.dumps(report,indent=2)+'\n')
  for measurement in measurements:print(json.dumps(measurement),flush=True)
  print(reportpath)
 finally:
  if process is not None and process.poll() is None:process.terminate();process.wait(timeout=5)
  # Restore only our test changes; preserve concurrent user edits if any.
  current=conf.read_bytes()
  suffix=('\n'.join(rules)+'\n').encode()
  if current.endswith(suffix):conf.write_bytes(current[:-len(suffix)])
  else:conf.write_bytes(current.replace(suffix,b''))
  subprocess.run(['hyprctl','reload','config-only'],capture_output=True)
