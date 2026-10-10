"""Generate original abstract PNGs and a 12-second synthetic test video.

Uses the Python standard library for artwork. Pass --ffmpeg PATH to an existing
FFmpeg binary for video generation. No source media is downloaded or reused.
"""
import argparse
import math
from pathlib import Path
import struct
import subprocess
import zlib


def png(path, color):
    width, height = 360, 640
    pixels = bytearray()
    for y in range(height):
        pixels.append(0)
        for x in range(width):
            ring = math.sin(math.hypot(x - 180, y - 230) / 19)
            light = max(0, 1 - math.hypot(x - 180, y - 230) / 420)
            for channel in color:
                pixels.append(max(0, min(255, int(channel * light + 22 * ring + 20))))
    def chunk(kind, data):
        return struct.pack('!I', len(data)) + kind + data + struct.pack('!I', zlib.crc32(kind + data) & 0xffffffff)
    path.write_bytes(b'\x89PNG\r\n\x1a\n' +
                    chunk(b'IHDR', struct.pack('!2I5B', width, height, 8, 2, 0, 0, 0)) +
                    chunk(b'IDAT', zlib.compress(bytes(pixels))) + chunk(b'IEND', b''))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--ffmpeg', required=True)
    args = parser.parse_args()
    output = Path(__file__).resolve().parents[2] / 'assets' / 'demo'
    output.mkdir(parents=True, exist_ok=True)
    for name, color in [('lantern', (210, 140, 55)), ('clock', (90, 65, 205)), ('letters', (45, 175, 180))]:
        png(output / (name + '.png'), color)
    subprocess.run([
        args.ffmpeg, '-y', '-f', 'lavfi', '-i', 'testsrc2=size=360x640:rate=24',
        '-f', 'lavfi', '-i', 'sine=frequency=440:sample_rate=44100', '-t', '12',
        '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-crf', '27', '-preset', 'fast',
        '-c:a', 'aac', '-b:a', '64k', '-movflags', '+faststart',
        str(output / 'demo_test.mp4'),
    ], check=True)


if __name__ == '__main__':
    main()
