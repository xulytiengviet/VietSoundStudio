"""Exercise the actual ABI with the local CPU model, no microphone or network."""
import ctypes as c
from pathlib import Path
import sys
import wave
import numpy as np

root = Path(sys.argv[1]).resolve()
native = c.CDLL(str(root / ('vss.dll' if sys.platform == 'win32' else 'libvss.so')))
render = native.vss_render
sink = c.CFUNCTYPE(c.c_int, c.c_void_p, c.c_int, c.c_int, c.c_int)
render.argtypes = [c.c_char_p, c.c_char_p, c.c_float, sink]
directory = str(root).encode()
text = 'xin chào việt nam . đây là giọng đọc tiếng việt trên máy tính của bạn .'.encode()


def run(rate, cancel=False, line=text):
    pcm = bytearray()
    steps = []
    @sink
    def save(data, count, index, total):
        steps.append((index, total))
        if data:
            pcm.extend(c.string_at(data, count * 2))
        return int(not cancel or index == 0)
    code = render(directory, line, rate, save)
    return code, pcm, steps


assert run(0.5)[0] == run(float('nan'))[0] == run(1, line=b' . ')[0] == 1
assert run(1, line=b'@')[0] == 1
assert render(b'missing', text, 1, sink(lambda *_: 1)) == 4
assert run(1, line=b'a'*100001)[0] == 1
# Plan a full 6,000-character input without waiting for the entire narration.
parts = []
@sink
def first(data, count, index, total):
    parts.append((index, total))
    return 0
assert render(directory, ('xin chào. ' * 600).replace('.', ' .').encode(), 1, first) == 2
assert parts == [(0, 600)]
assert run(1, True)[::2] == (2, [(0, 2), (1, 2)])
lengths = []
for rate in (0.75, 1, 1.4):
    result, audio, steps = run(rate)
    assert (result, steps) == (0, [(0, 2), (1, 2), (2, 2)]), (result, steps)
    samples = np.frombuffer(audio, '<i2').astype(float)
    lengths.append(len(samples) / 22050)
    rms = np.mean(samples**2)**.5
    assert 100 < rms < 20000 and np.max(abs(samples)) <= 30001
    print(rate, 'seconds', round(lengths[-1], 3), 'RMS', round(rms))
    if rate == 1:
        with wave.open('build/smoke.wav', 'wb') as f:
            f.setparams((1, 2, 22050, 0, 'NONE', ''))
            f.writeframes(audio)
assert lengths[0] > lengths[1] > lengths[2] > 1
