#!/usr/bin/env python3
"""Deploy Local Offers on Freshlyfish while preserving other applications and SSL."""
import datetime
import hashlib
import json
import os
import pathlib
import re
import shutil
import sqlite3
import subprocess
import tarfile
import time
import urllib.request
import zipfile

base = pathlib.Path('/opt/local-offers')
archive = pathlib.Path('/root/local-offers-live.zip')
domain = 'freshlyfish.starlosoft.com'
port = 5183
stamp = datetime.datetime.now(datetime.timezone.utc).strftime('%Y%m%dT%H%M%SZ')

def run(*args, **kwargs):
    return subprocess.run(args, check=True, text=True, **kwargs)

for folder in ('releases', 'runtime', 'backups'):
    (base / folder).mkdir(parents=True, exist_ok=True)
backup = base / 'backups' / stamp
backup.mkdir(mode=0o700)
database = pathlib.Path('/var/lib/local-offers/auth.sqlite')
if database.exists():
    # SQLite's online backup API includes committed WAL data without stopping live sign-ins.
    with sqlite3.connect(str(database)) as source_db:
        with sqlite3.connect(str(backup / 'auth.sqlite')) as backup_db:
            source_db.backup(backup_db)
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
env_file.write_text(f'APP_ORIGIN=https://{domain}\nPORT={port}\nHOST=127.0.0.1\nAUTH_DB_PATH=/var/lib/local-offers/auth.sqlite\nRAZORPAY_CONFIG_PATH=/var/lib/local-offers/razorpay.env\nFIREBASE_CONFIG_PATH=/var/lib/local-offers/firebase.env\nGOOGLE_CLIENT_ID=876319259598-tlpj4cmppikje7clrtgj8v77cjgapb1c.apps.googleusercontent.com\n')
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

site = pathlib.Path('/etc/nginx/sites-available/freshly_api')
original = site.read_text()
shutil.copy2(site, backup / 'nginx.before.conf')
# Keep the prior static deployment untouched and archive a copy for rollback.
static_app = pathlib.Path('/var/www/local-offers')
if static_app.is_dir():
    shutil.copytree(static_app, backup / 'previous-static-app')
old_block = '''    location = /local-offers { return 301 /local-offers/; }
    location = /local-offers/manifest.json {
        types { }
        default_type application/manifest+json;
    }

    location /local-offers/ {
        add_header Cache-Control "no-cache";
        try_files $uri /local-offers/index.html;
    }'''
new_block = f'''    location = /local-offers {{ return 301 /local-offers/; }}
    location ^~ /local-offers/ {{
        proxy_pass http://127.0.0.1:{port};
        proxy_set_header Host $host;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }}'''
if original.count(old_block) == 1:
    replacement = original.replace(old_block, new_block)
elif original.count(new_block) == 1:
    replacement = original
else:
    raise RuntimeError('Unexpected Local Offers route; leaving Nginx unchanged')
site.write_text(replacement)
try:
    run('nginx', '-t')
    run('systemctl', 'reload', 'nginx')
    # Nginx graceful reload can briefly keep old workers serving the static app.
    for attempt in range(15):
        try:
            public_health = json.load(urllib.request.urlopen(f'https://{domain}/local-offers/api/health', timeout=5))
            if not public_health.get('ok'):
                raise RuntimeError('Public API health failed')
            break
        except Exception:
            if attempt == 14:
                raise
            time.sleep(1)
except Exception:
    site.write_text(original)
    run('nginx', '-t')
    run('systemctl', 'reload', 'nginx')
    run('systemctl', 'disable', '--now', 'local-offers.service')
    raise

print(json.dumps({'release': str(release), 'backup': str(backup), 'url': f'https://{domain}/local-offers/', 'health': data}))
