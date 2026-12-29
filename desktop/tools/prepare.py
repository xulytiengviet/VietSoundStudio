"""Build-time only. Generate a Vietnamese phoneme index and weight-only INT8 graph."""
import ctypes as c
import hashlib
import json
from pathlib import Path
import shutil
import urllib.request
import zipfile

import espeakng_loader
import numpy as np
import onnx
from onnx import helper, numpy_helper as nh

root = Path('build')
assets = root / 'assets'
assets.mkdir(exist_ok=True, parents=True)
base = 'https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/vi/vi_VN/vais1000/medium/vi_VN-vais1000-medium.onnx'


def obtain(file, url, digest):
    path = root / file
    if not path.exists():
        urllib.request.urlretrieve(url, path)
    if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
        raise ValueError(f'Unexpected SHA256: {file}')
    return path


def quantize(model_path):
    model = onnx.load(model_path)
    graph = model.graph
    nodes = []
    kernels = {n.input[1]: int(n.op_type == 'ConvTranspose') for n in graph.node
               if n.op_type in ('Conv', 'ConvTranspose')}
    for w in list(graph.initializer):
        if w.name not in kernels or len(w.dims) != 3:
            continue
        axis = kernels[w.name]
        a = nh.to_array(w)
        scale = np.maximum(np.abs(a).max(axis=tuple(i for i in range(3) if i != axis),
                                        keepdims=True) / 127, np.float32(1e-12))
        q = np.clip(np.rint(a / scale), -127, 127).astype(np.int8)
        names = [w.name + suffix for suffix in ('.q', '.scale', '.zero')]
        nodes.append(helper.make_node('DequantizeLinear', names, [w.name], axis=axis))
        graph.initializer.remove(w)
        for item, name in zip((q, scale.flatten(), np.zeros(scale.size, np.int8)), names):
            graph.initializer.append(nh.from_array(item, name))
    if len(nodes) != 132:
        raise ValueError('Unexpected model topology')
    original = list(graph.node)
    del graph.node[:]
    graph.node.extend(nodes + original)
    onnx.checker.check_model(model)
    output = assets / 'vi.int8.onnx'
    onnx.save(model, output)
    print('Quantized kernels:', len(nodes), 'bytes:', output.stat().st_size,
          'sha256:', hashlib.sha256(output.read_bytes()).hexdigest())


def pronunciations(config):
    ids = json.loads(config.read_text(encoding='utf8'))['phoneme_id_map']
    lib = espeakng_loader.load_library()
    if lib.espeak_Initialize(2, 0, espeakng_loader.get_data_path().encode(), 0) <= 0:
        raise RuntimeError('eSpeak initialization failed')
    if lib.espeak_SetVoiceByName(b'vi'):
        raise RuntimeError('Missing Vietnamese phonemizer')
    lib.espeak_TextToPhonemes.restype = c.c_char_p
    with (assets / 'vi.tsv').open('w', encoding='utf8', newline='\n') as out:
        for word in (root / 'words.txt').read_text(encoding='utf8').splitlines():
            p = c.c_char_p(word.encode())
            ipa = lib.espeak_TextToPhonemes(c.byref(p), 1, 2).decode()
            values = [str(i) for char in ipa for i in ids.get(char, [])]
            if values and len(values) <= 48:
                print(word, ' '.join(values), sep='\t', file=out)


quantize(obtain('voice.onnx', base, 'ec7c89e2c85f4d1edc24b6120c18aaf1bda614f06b511567eb9c7c0de15e2dab'))
pronunciations(obtain('voice.onnx.json', base + '.json', 'fafb9da1354ed4b77c31af228ed41fb41cd825c14cffa105454b25e6ae751ee0'))
ort = obtain('ort.zip', 'https://api.nuget.org/v3-flatcontainer/microsoft.ml.onnxruntime/1.20.1/microsoft.ml.onnxruntime.1.20.1.nupkg',
             '9c32108e9a1c78b090a95c2a219f244dd5f067d4caf68fb0f967103f3f20839c')
with zipfile.ZipFile(ort) as archive:
    for name in archive.namelist():
        if name.startswith(('build/native/include/', 'runtimes/win-x64/native/', 'runtimes/win-x86/native/',
                            'runtimes/linux-x64/native/')):
            archive.extract(name, root / 'ort')
    for name in ['LICENSE', 'ThirdPartyNotices.txt']:
        (assets / ('ORT-' + name)).write_bytes(archive.read(name))
for name in ['LICENSE', 'NOTICE.txt']:
    shutil.copyfile(name, assets / name)
