"""Capture genuine emulator pixels; credentials and raw native logs stay ignored."""
import argparse
import hashlib
import json
import os
import pathlib
import re
import shutil
import struct
import subprocess
import time

ROOT = pathlib.Path(__file__).resolve().parents[2]
parser = argparse.ArgumentParser()
parser.add_argument('--api', action='store_true')
parser.add_argument('--fixture', default='build/phase2c-local-fixture-5.json')
args = parser.parse_args()
mode = 'api' if args.api else 'demo'
device_id = os.environ.get('ANDROID_DEVICE', 'emulator-5554')
assert re.fullmatch(r'emulator-\d+', device_id), 'Use a local emulator.'
adb = os.environ.get('ADB_EXECUTABLE') or shutil.which('adb') or 'adb'
flutter = os.environ.get('FLUTTER_EXECUTABLE') or shutil.which('flutter') or 'flutter'
run = str(time.time_ns())
output = ROOT / 'build/screenshots/rebranding'
command = ['cmd.exe', '/d', '/c', flutter, 'test', 'integration_test/dramamei_branding_test.dart', '-d', device_id,
           '--no-pub', '--no-uninstall', '--dart-define=CAPTURE_RUN=' + run]
if args.api:
    fixture = (ROOT / args.fixture).resolve()
    assert fixture.parent == ROOT / 'build' and re.fullmatch(r'phase2c-local-fixture(?:-\d+)?\.json', fixture.name)
    command += ['--dart-define-from-file=' + str(fixture)]
else:
    command += ['--dart-define=APP_ENV=local_demo']


def device(*arguments):
    return subprocess.run([adb, '-s', device_id, *arguments], stdout=subprocess.PIPE,
                          stderr=subprocess.PIPE, timeout=30)


seen = set()
started = time.monotonic()
log = ROOT / 'build' / ('rebranding-native-' + mode + '-' + run + '.log')
with log.open('wb') as stream:
    process = subprocess.Popen(command, cwd=str(ROOT), stdout=stream, stderr=subprocess.STDOUT)
    while process.poll() is None:
        if time.monotonic() - started > 1200:
            process.terminate()
            raise SystemExit('Native verification timed out; do not count it as passed.')
        state = device('exec-out', 'run-as', 'com.dramamei.app', 'cat', 'cache/phase2d-visual-ready.json')
        try:
            ready = json.loads(state.stdout)
        except (ValueError, UnicodeError):
            time.sleep(1)
            continue
        name = ready.get('name', '')
        if ready.get('run') == run and name not in seen:
            assert re.fullmatch(r'(demo|api)/(en|ar)-(dark|light)-(home|settings|wallet|about|rewards)', name)
            assert name.startswith(mode + '/')
            time.sleep(.4)
            screenshot = device('exec-out', 'screencap', '-p')
            assert screenshot.returncode == 0 and screenshot.stdout.startswith(b'\x89PNG\r\n\x1a\n')
            destination = output / (name + '.png')
            destination.parent.mkdir(parents=True, exist_ok=True)
            destination.write_bytes(screenshot.stdout)
            ack = subprocess.run([adb, '-s', device_id, 'shell', 'run-as', 'com.dramamei.app', 'sh', '-c',
                                  '"cat > cache/phase2d-visual-ack.json"'],
                                 input=json.dumps(ready, separators=(',', ':')).encode(),
                                 stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=30)
            assert ack.returncode == 0, 'Native screenshot acknowledgement failed.'
            seen.add(name)
            print('Captured ' + name, flush=True)
        time.sleep(.4)
    code = process.wait()
print('Native test exit={} screenshots={}'.format(code, len(seen)), flush=True)
if code != 0 or len(seen) != 20:
    raise SystemExit(1)
entries = []
for path in sorted((output / mode).glob('*.png')):
    data = path.read_bytes()
    width, height = struct.unpack('>II', data[16:24])
    entries.append({'file': path.name, 'width': width, 'height': height,
                    'sha256': hashlib.sha256(data).hexdigest()})
(output / mode / 'manifest.json').write_text(json.dumps({
    'baseline_commit': '7756c9cff0e02e485cc4d160491e1486882ab369',
    'mode': 'local_api' if args.api else 'local_demo', 'native_test_passed': True,
    'screenshots': entries}, indent=2) + '\n', encoding='utf8')
