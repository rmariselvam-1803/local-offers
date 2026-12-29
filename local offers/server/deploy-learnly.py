#!/usr/bin/env python3
"""Deploy Local Offers beside Learnly; preserve existing Learnly routes/services."""
import datetime
import hashlib
import json
import os
import pathlib
import re
import shutil
import subprocess
import tarfile
import time
import urllib.request
import zipfile

base = pathlib.Path('/opt/local-offers')
archive = pathlib.Path('/root/local-offers-live.zip')
domain = 'skill2job.starlosoft.com'
port = 5183
stamp = datetime.datetime.now(datetime.timezone.utc).strftime('%Y%m%dT%H%M%SZ')

def run(*args, **kwargs):
    return subprocess.run(args, check=True, text=True, **kwargs)

for folder in ('releases', 'runtime', 'backups'):
    (base / folder).mkdir(parents=True, exist_ok=True)
backup = base / 'backups' / stamp
backup.mkdir(mode=0o700)
release = base / 'releases' / stamp
release.mkdir()
with zipfile.ZipFile(archive) as z:
    for entry in z.infolist():
        entry.filename = entry.filename.replace('\\', '/')
        target = (release / entry.filename).resolve()
        if not target.is_relative_to(release):
            raise RuntimeError('Archive path escaped the release directory')
        if entry.is_dir():
            target.mkdir(parents=True, exist_ok=True)
        else:
            target.parent.mkdir(parents=True, exist_ok=True)
            with z.open(entry) as src, target.open('wb') as dst:
                shutil.copyfileobj(src, dst)

node_link = base / 'runtime' / 'current'
if not node_link.exists():
    source = 'https://nodejs.org/dist/latest-v24.x/'
    checksums = urllib.request.urlopen(source + 'SHASUMS256.txt', timeout=40).read().decode()
    matches = re.findall(r'^([a-f0-9]{64})\s+(node-v24\.[0-9.]+-linux-x64\.tar\.xz)$', checksums, re.M)
    if len(matches) != 1:
        raise RuntimeError('Could not select the official Node 24 Linux runtime')
    expected, filename = matches[0]
    runtime_archive = base / 'runtime' / filename
    urllib.request.urlretrieve(source + filename, runtime_archive)
    if hashlib.sha256(runtime_archive.read_bytes()).hexdigest() != expected:
        raise RuntimeError('Node runtime checksum mismatch')
    with tarfile.open(runtime_archive, 'r:xz') as t:
        t.extractall(base / 'runtime', filter='data')
    node_link.symlink_to(base / 'runtime' / filename.removesuffix('.tar.xz'))

env = os.environ.copy()
env['PATH'] = str(node_link / 'bin') + ':' + env['PATH']
env['npm_config_cache'] = str(base / 'npm-cache')
run(str(node_link / 'bin' / 'node'), '--version')
run(str(node_link / 'bin' / 'npm'), 'ci', '--omit=dev', '--ignore-scripts', cwd=release, env=env)

if subprocess.run(['id', 'localoffers'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode:
    run('useradd', '--system', '--home', str(base), '--shell', '/usr/sbin/nologin', 'localoffers')
run('install', '-d', '-o', 'localoffers', '-g', 'localoffers', '-m', '0700', '/var/lib/local-offers')
env_file = release / '.env'
env_file.write_text(f'APP_ORIGIN=https://{domain}\nPORT={port}\nHOST=127.0.0.1\nAUTH_DB_PATH=/var/lib/local-offers/auth.sqlite\n')
shutil.chown(env_file, user='root', group='localoffers')
env_file.chmod(0o640)

current = base / 'current'
if current.is_symlink():
    (backup / 'previous-release.txt').write_text(str(current.resolve()))
    current.unlink()
elif current.exists():
    raise RuntimeError('Refusing to replace an unexpected existing application directory')
current.symlink_to(release)

unit = pathlib.Path('/etc/systemd/system/local-offers.service')
if unit.exists():
    shutil.copy2(unit, backup / unit.name)
unit.write_text('''[Unit]
Description=Local Offers Node API and Flutter Web
After=network.target

[Service]
Type=simple
User=localoffers
Group=localoffers
WorkingDirectory=/opt/local-offers/current
Environment=NODE_ENV=production
EnvironmentFile=/opt/local-offers/current/.env
ExecStart=/opt/local-offers/runtime/current/bin/node /opt/local-offers/current/scripts/preview-flutter.mjs
Restart=on-failure
RestartSec=3
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ProtectHome=true
ReadWritePaths=/var/lib/local-offers

[Install]
WantedBy=multi-user.target
''')
run('systemctl', 'daemon-reload')
run('systemctl', 'enable', '--now', 'local-offers.service')
run('systemctl', 'restart', 'local-offers.service')
health = f'http://127.0.0.1:{port}/local-offers/api/health'
for attempt in range(15):
    try:
        data = json.load(urllib.request.urlopen(health, timeout=3))
        if data.get('ok'):
            break
    except Exception:
        if attempt == 14:
            raise
        time.sleep(1)

site = pathlib.Path('/etc/nginx/sites-available') / domain
original = site.read_text()
shutil.copy2(site, backup / 'nginx.before.conf')
if 'location ^~ /local-offers/' not in original:
    marker = '    location = / { return 302 /app/; }'
    if original.count(marker) != 1:
        raise RuntimeError('Unexpected existing Nginx configuration; leaving it unchanged')
    block = f'''    location = /local-offers {{ return 301 /local-offers/; }}
    location ^~ /local-offers/ {{
        proxy_pass http://127.0.0.1:{port};
        proxy_set_header Host $host;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }}
'''
    site.write_text(original.replace(marker, block + marker))
    try:
        run('nginx', '-t')
    except Exception:
        site.write_text(original)
        raise
    run('systemctl', 'reload', 'nginx')

print(json.dumps({'release': str(release), 'backup': str(backup), 'url': f'https://{domain}/local-offers/', 'health': data}))
