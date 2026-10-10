"""Coordinate real Pixel_8 screenshots; all raw Flutter/Gradle logs stay ignored."""
import argparse, json, pathlib, subprocess, time, io, zipfile, shutil, hashlib, struct, os
root=pathlib.Path(__file__).resolve().parents[2]
parser=argparse.ArgumentParser();parser.add_argument('--corrections',action='store_true');parser.add_argument('--system-bars',action='store_true');parser.add_argument('--variant',choices=['en-dark','ar-dark','en-light','ar-light']);parser.add_argument('--baseline',action='store_true');parser.add_argument('--api',action='store_true');parser.add_argument('--fixture',default='build/phase2c-local-fixture-3.json');parser.add_argument('--screen',action='append',choices=['home','series','player','wallet','rewards','profile','settings','player-locked','player-unavailable']);args=parser.parse_args()
if args.baseline: parser.error('Historical monorepo baselines remain in the preserved original repository; use this project for current captures.')
selected=list(dict.fromkeys(args.screen or []))
assert not (args.corrections and (args.baseline or selected))
assert not args.variant or args.corrections
assert not args.system_bars or (args.corrections and not args.variant)
target='integration_test/phase2d_system_bars_test.dart' if args.system_bars else 'integration_test/phase2d_corrections_test.dart' if args.corrections else 'integration_test/phase2d_before_test.dart' if args.baseline else 'integration_test/phase2d_visual_test.dart'
run=str(time.time_ns());prefix=('corrections-api' if args.api else 'corrections-demo') if args.corrections else 'before' if args.baseline else 'after-api' if args.api else 'after'
project=root/'build'/('phase2d-baseline-'+run) if args.baseline else root
baseline='e05cd74aca2682355259673322440270ddb8662b'
output=root/'build/screenshots/phase2d';output.mkdir(parents=True,exist_ok=True)
adb=os.environ.get('ADB_EXECUTABLE') or shutil.which('adb') or 'adb'
flutter=os.environ.get('FLUTTER_EXECUTABLE') or shutil.which('flutter') or 'flutter'
android_device=os.environ.get('ANDROID_DEVICE','emulator-5554')
import re
assert re.fullmatch(r'emulator-\d+',android_device),'Use a local Android emulator.'
def device(*command):return subprocess.run([adb,'-s',android_device,*command],stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=30)
log=root/'build'/('phase2d-'+prefix+'-'+run+'.log')
command=['cmd.exe','/d','/c',flutter,'test',target,'-d',android_device,'--no-pub','--no-uninstall','--dart-define=CAPTURE_RUN='+run]
if args.variant:command+=['--dart-define=CAPTURE_VARIANT='+args.variant]
if selected:
    assert not args.baseline,'The original baseline is captured as a complete set.'
    command+=['--dart-define=CAPTURE_SCREEN='+','.join(selected)]
if args.api:
    import re
    fixture=(root/args.fixture).resolve()
    assert fixture.parent==root/'build' and re.fullmatch(r'phase2c-local-fixture(?:-\d+)?\.json',fixture.name),'Use an ignored local fixture only.'
    command+=['--dart-define-from-file='+str(fixture)]
else:command+=['--dart-define=APP_ENV=local_demo']
seen=set();start=time.monotonic()
with log.open('wb') as stream:
    if args.baseline:
        project.mkdir(parents=True,exist_ok=False)
        archive=subprocess.run(['git','archive','--format=zip',baseline],cwd=str(root),stdout=subprocess.PIPE,stderr=subprocess.PIPE,check=True)
        with zipfile.ZipFile(io.BytesIO(archive.stdout)) as bundle:
            for name in bundle.namelist(): assert str((project/name).resolve()).startswith(str(project)+os.sep)
            bundle.extractall(str(project))
        (project/'integration_test').mkdir(exist_ok=True)
        for name in ['phase2d_before_test.dart','phase2d_capture.dart']:
            shutil.copyfile(str(root/'integration_test'/name),str(project/'integration_test'/name))
        subprocess.run(['cmd.exe','/d','/c',flutter,'pub','get','--offline','--enforce-lockfile'],cwd=str(project),stdout=stream,stderr=subprocess.STDOUT,check=True)
    process=subprocess.Popen(command,cwd=str(project),stdout=stream,stderr=subprocess.STDOUT)
    while process.poll() is None:
        if time.monotonic()-start>1200:
            process.terminate();raise SystemExit('Visual verification timed out; do not count it as passed.')
        state=device('exec-out','run-as','com.dramamei.app','cat','cache/phase2d-visual-ready.json')
        try:ready=json.loads(state.stdout)
        except (ValueError,UnicodeError):time.sleep(1);continue
        name=ready.get('name','')
        if ready.get('run')==run and name not in seen:
            import re
            assert re.fullmatch(r'(before|after|after-api|corrections-demo|corrections-api)/[a-z0-9-]+',name)
            assert name.startswith(prefix+'/')
            time.sleep(.4)
            # Android's one-time immersive hint is system UI, not Flutter content.
            # Acknowledge its actual button before capturing review evidence.
            import xml.etree.ElementTree as ET
            device('shell','uiautomator','dump','/sdcard/dramamei-phase2d-ui.xml')
            hierarchy=device('exec-out','cat','/sdcard/dramamei-phase2d-ui.xml')
            try:
                for node in ET.fromstring(hierarchy.stdout).iter('node'):
                    if node.get('text') == 'Got it' and node.get('package') == 'com.android.systemui':
                        bounds=list(map(int,re.findall(r'\d+',node.get('bounds',''))))
                        if len(bounds)==4:
                            device('shell','input','tap',str((bounds[0]+bounds[2])//2),str((bounds[1]+bounds[3])//2))
                            time.sleep(.5)
            except ET.ParseError: pass
            screenshot=device('exec-out','screencap','-p');assert screenshot.returncode==0 and screenshot.stdout.startswith(b'\x89PNG\r\n\x1a\n')
            destination=output/(name+'.png');destination.parent.mkdir(parents=True,exist_ok=True);destination.write_bytes(screenshot.stdout)
            payload=json.dumps(ready,separators=(',',':')).encode()
            ack=subprocess.run([adb,'-s',android_device,'shell','run-as','com.dramamei.app','sh','-c','"cat > cache/phase2d-visual-ack.json"'],input=payload,stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=30)
            assert ack.returncode==0,'Screenshot acknowledgement failed'
            seen.add(name);print('Captured '+name,flush=True)
        time.sleep(.4)
    code=process.wait()
expected=12 if args.system_bars else ((7 if args.api else 9)*(1 if args.variant else 4)) if args.corrections else 5 if args.baseline else (2 if args.api else 4)*len(selected) if selected else 8 if args.api else 28
print('Native visual test exit='+str(code)+' screenshots='+str(len(seen)),flush=True)
if code!=0 or len(seen)!=expected:raise SystemExit(1)
entries=[]
for path in sorted((output/prefix).glob('*.png')):
    data=path.read_bytes();width,height=struct.unpack('>II',data[16:24])
    entries.append({'file':path.name,'width':width,'height':height,'sha256':hashlib.sha256(data).hexdigest()})
(output/prefix/'manifest.json').write_text(json.dumps({'baseline_commit':baseline,'mode':'local_api' if args.api else 'local_demo','native_test_passed':True,'screenshots':entries},indent=2)+'\n',encoding='utf8')
