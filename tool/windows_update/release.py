import base64
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile
from datetime import datetime, timezone
from pathlib import Path


TOOLS = Path(__file__).resolve().parent
ARTIFACTS = Path('build/artifacts')
FEED = Path('build/feed')
ROOT = 'https://raw.githubusercontent.com/AprDeci/bili-music/windows-updates'
RELEASES = 'https://github.com/AprDeci/bili-music/releases/download'
ARCHES = ('x64', 'arm64')


def version():
    tag = os.environ['GITHUB_REF_NAME']
    if not re.fullmatch(r'v[0-9]+\.[0-9]+\.[0-9]+', tag):
        raise ValueError('Expected a stable vX.Y.Z tag')
    pubspec = Path('pubspec.yaml').read_text(encoding='utf-8')
    if not re.search(rf'^version:\s*{re.escape(tag[1:])}(?:\+\d+)?\s*$', pubspec, re.M):
        raise ValueError('Tag and pubspec version differ')
    return tag[1:]


def profile(arch):
    path = TOOLS / f'{arch}.keys.json'
    data = json.loads(path.read_text(encoding='utf-8'))
    if data['feedUrl'] != f'{ROOT}/{arch}/app-archive.json':
        raise ValueError(f'Unexpected feed URL for {arch}')
    if data['activeKeyId'] not in data['publicKeys']:
        raise ValueError(f'Missing active key for {arch}')
    return data


def write_json(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data), encoding='utf-8')


def build(arch):
    command = [shutil.which('flutter'), 'build', 'windows', '--release']
    if os.environ.get('SIGNED_UPDATES') == 'true':
        version()
        keys = profile(arch)
        defines = Path('build/windows-update-defines.json')
        write_json(defines, {
            'WINDOWS_UPDATE_ARCHIVE_URL': keys['feedUrl'],
            'WINDOWS_UPDATE_PUBLIC_KEYS': json.dumps(keys['publicKeys']),
        })
        command.append(f'--dart-define-from-file={defines}')
    subprocess.run(command, check=True)


def package(arch, tag):
    suffix = '-arm64' if arch == 'arm64' else ''
    installer = ARTIFACTS / f'bilimusic-{tag}-windows{suffix}-setup.exe'
    target = ARTIFACTS / f'bilimusic-{tag}-windows-{arch}-update.zip'
    if not 0 < installer.stat().st_size < 256 * 1024 * 1024:
        raise ValueError('Unexpected installer size')
    with zipfile.ZipFile(target, 'w', compression=zipfile.ZIP_STORED) as archive:
        archive.writestr(zipfile.ZipInfo('setup.exe'), installer.read_bytes())
    if target.stat().st_size > 256 * 1024 * 1024:
        raise ValueError('Update exceeds 256 MiB')
    return {
        'kind': 'zip',
        'url': f'{RELEASES}/{tag}/{target.name}',
        'length': target.stat().st_size,
        'sha256': hashlib.sha256(target.read_bytes()).hexdigest(),
    }


def sign(arch, current, bundle, passphrase):
    profile(arch)
    tag = f'v{current}'
    index = FEED / arch / 'app-archive.json'
    descriptor = FEED / arch / tag / 'release.json'
    if index.exists():
        previous = json.loads(index.read_text(encoding='utf-8'))['items'][0]['version']
        if tuple(map(int, previous.split('.'))) >= tuple(map(int, current.split('.'))):
            raise ValueError('Refusing to republish or downgrade a signed update')
    identity = {'platform': 'windows', 'channel': 'stable', 'version': current}
    common = {'schemaVersion': 3, 'appName': 'bilimusic'}
    write_json(descriptor, {
        **common, **identity,
        'packageId': f'bilimusic.{arch}',
        'generatedAt': datetime.now(timezone.utc).isoformat(),
        'artifact': package(arch, tag),
        'install': {'strategy': 'bilimusicInno'},
    })
    write_json(index, {
        **common,
        'items': [{**identity, 'release': f'{ROOT}/{arch}/{tag}/release.json'}],
    })
    cli = ['dart', 'run', 'desktop_updater:release']
    options = ['--base-url', f'{ROOT}/{arch}/', '--key-profile', str(TOOLS / f'{arch}.keys.json')]
    with tempfile.TemporaryDirectory() as tmp:
        encrypted = Path(tmp) / 'key.dukey'
        encrypted.write_bytes(base64.b64decode(bundle.strip(), validate=True))
        subprocess.run([
            *cli, 'keys', 'import', *options, '--input', str(encrypted),
            '--passphrase-env', 'WINDOWS_UPDATE_PASSPHRASE',
        ], env={**os.environ, 'WINDOWS_UPDATE_PASSPHRASE': passphrase}, check=True)
    subprocess.run([
        *cli, 'sign', *options, '--release', str(descriptor), '--app-archive', str(index),
    ], check=True)


def main(args):
    if len(args) == 2 and args[0] == 'build' and args[1] in ARCHES:
        build(args[1])
    elif args == ['sign']:
        current = version()
        bundles = {a: os.environ.pop(f'WINDOWS_UPDATE_{a.upper()}_BUNDLE') for a in ARCHES}
        passphrase = os.environ.pop('WINDOWS_UPDATE_PASSPHRASE')
        for arch in ARCHES:
            sign(arch, current, bundles[arch], passphrase)
    else:
        raise SystemExit('Usage: release.py build <x64|arm64> | sign')


if __name__ == '__main__':
    main(sys.argv[1:])
