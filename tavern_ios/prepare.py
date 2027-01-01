"""Materialize shared sources for the standalone Flutter target, without the host application."""
from pathlib import Path
import shutil
import subprocess
import sys

target = Path(__file__).resolve().parent
source = target.parent / 'app'
subprocess.run([sys.executable, str(source / 'tool/l10n_merge.py'), '--no-gen'], check=True)


def shared(src, dest, ignore=None):
    # Only replace the local build inputs maintained by this script.
    if dest.is_symlink() or dest.resolve().parent != dest.parent.resolve():
        raise ValueError(dest)
    if dest.exists():
        shutil.rmtree(dest)
    shutil.copytree(src, dest, ignore=ignore)


def omit_host(directory, names):
    if Path(directory) == source / 'lib':
        return {'main.dart', 'app.dart', 'dev'}
    if Path(directory) == source / 'lib/l10n':
        return {'gen', 'parts'}
    return set()


shared(source / 'lib', target / 'lib/shared', omit_host)
shared(source / 'shaders', target / 'shaders')
for name in ('fonts', 'tavern', 'islands', 'whale', 'sounds', 'companion', 'licenses', 'tiles/glassy'):
    shared(source / 'assets' / name, target / 'assets' / name)

native = target / 'ios/Runner/Shared'
native.mkdir(exist_ok=True)
for name in ('FeelChannel.swift', 'IslandsChannel.swift', 'VoiceChannel.swift',
             'IOSAudioSessionCoordinator.swift', 'DshAudioSafe.h', 'DshAudioSafe.m'):
    shutil.copyfile(source / 'ios/Runner' / name, native / name)
