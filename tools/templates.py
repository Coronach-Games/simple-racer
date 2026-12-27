"""Extract just the desktop x64 templates into the lab's temporary Godot home."""
import shutil
import sys
from pathlib import Path
from zipfile import ZipFile

archive, project, destination = map(Path, sys.argv[1:])
destination.mkdir(parents=True, exist_ok=True)
with ZipFile(archive) as bundle:
    for mode in ('release', 'debug'):
        for name in (f'linux_{mode}.x86_64', f'windows_{mode}_x86_64.exe'):
            with bundle.open('templates/' + name) as src, (destination / name).open('wb') as dst:
                shutil.copyfileobj(src, dst)

with (project / 'export_presets.cfg').open('w') as presets:
    for i, (name, platform) in enumerate([('Linux', 'Linux'), ('Windows', 'Windows Desktop')]):
        presets.write(f'''[preset.{i}]
name="{name}"
platform="{platform}"
runnable=true
export_filter="all_resources"
include_filter=""
exclude_filter=""

[preset.{i}.options]
binary_format/architecture="x86_64"
binary_format/embed_pck=true
application/modify_resources=false
debug/export_console_wrapper=0

''')
