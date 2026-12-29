"""Check files after extracting the QA installer with 7-Zip into a new directory."""
from pathlib import Path
import hashlib
import sys

arch, folder = sys.argv[1:]
if arch not in ['x64', 'x86']:
    raise ValueError(arch)
folder = Path(folder)
files = {name: Path('build/assets',name) for name in [
    'vi.tsv','vi.int8.onnx','LICENSE','NOTICE.txt','ORT-LICENSE','ORT-ThirdPartyNotices.txt']}
for f in ['VietSoundStudio.exe', 'vss.dll', 'vcruntime140.dll', 'msvcp140.dll', 'msvcp140_1.dll'] + (
        ['vcruntime140_1.dll'] if arch == 'x64' else []):
    files[f] = Path('build',arch,f)
files['onnxruntime.dll'] = Path('build/ort/runtimes','win-'+arch,'native/onnxruntime.dll')
for name, src in files.items():
    data = (folder/name).read_bytes()
    if src.read_bytes() != data:
        raise ValueError(name)
    if name.endswith(('.exe','.dll')):
        offset = int.from_bytes(data[60:64],'little')
        if data[offset:offset+4] != b'PE\0\0' or int.from_bytes(data[offset+4:offset+6],'little') != (
                0x8664 if arch == 'x64' else 0x14c):
            raise ValueError('PE mismatch: ' + name)
    print(hashlib.sha256(data).hexdigest(), name)
extra = {f.relative_to(folder).as_posix() for f in folder.rglob('*') if f.is_file()} - set(files)
if extra - {'Uninstall.exe','$PLUGINSDIR/System.dll'}:
    raise ValueError(extra)
print('Verified payload:', arch, len(files), 'NSIS-generated files outside comparison:', extra)
