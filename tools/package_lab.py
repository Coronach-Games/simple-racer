"""Prepare private share files from the tested Lab 03 desktop exports. No upload."""
import hashlib
import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile

ROOT = Path(__file__).resolve().parents[1]
BUILDS = Path(os.environ.get('RACER_OUT', ROOT / '.godot/lab-builds/03'))
NOTICES = {
    'LICENSE.txt': 'b0435e3b3e4e55238f05f4b306f30524a1b2e20147810d436eaa554fa6855c80',
    'COPYRIGHT.txt': 'cb1980c88089573bcacd7221d777c689bb8bbd778799f24c27fca0fe5f774d6d',
}


def notice(name, expected):
    cache = Path(os.environ.get('RACER_CACHE', Path.home() / '.cache/simple-racer'))
    cache.mkdir(parents=True, exist_ok=True)
    path = cache / ('godot-4.7.2-' + name)
    url = f'https://raw.githubusercontent.com/godotengine/godot/4.7.2-stable/{name}'
    data = path.read_bytes() if path.exists() else subprocess.check_output(
        ['curl', '-fsSL', '--max-time', '30', url])
    if hashlib.sha256(data).hexdigest() != expected:
        raise ValueError(f'Unexpected checksum: {name}')
    if not path.exists():
        path.write_bytes(data)
    return data


def digest(stream):
    return hashlib.file_digest(stream, 'sha256').hexdigest()


def main():
    out = BUILDS / 'share'
    out.mkdir(parents=True, exist_ok=True)
    notices = {name: notice(name, checksum) for name, checksum in NOTICES.items()}
    checksums = []
    with TemporaryDirectory(dir=out) as tmp:
        for platform, ext in [('Windows', 'exe'), ('Linux', 'x86_64')]:
            binary = BUILDS / f'simple-racer-lab.{ext}'
            package = Path(tmp) / f'Simple-Racer-Lab-03-{platform}-x64.zip'
            with ZipFile(package, 'w', ZIP_DEFLATED, compresslevel=5) as archive:
                archive.write(binary, binary.name)
                archive.write(ROOT / 'tools/playtest.txt', 'PLAY-ME.txt')
                for name, data in notices.items():
                    archive.writestr('Godot-' + name, data)
            with ZipFile(package) as archive, binary.open('rb') as src, archive.open(binary.name) as packed:
                if archive.testzip() or digest(src) != digest(packed):
                    raise ValueError(f'Archive verification failed: {package.name}')
            with package.open('rb') as stream:
                checksums.append(f'{digest(stream)}  {package.name}\n')
        (Path(tmp) / 'SHA256SUMS').write_text(''.join(checksums))
        for file in Path(tmp).iterdir():
            file.replace(out / file.name)
    print(f'Verified playtest files: {out}')


if __name__ == '__main__':
    main()
