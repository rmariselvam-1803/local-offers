#!/usr/bin/env python3
"""Remove only this chat's Local Offers service/route, retaining a rollback archive."""
import datetime
import pathlib
import shutil
import subprocess

base = pathlib.Path('/opt/local-offers')
site = pathlib.Path('/etc/nginx/sites-available/skill2job.starlosoft.com')
stamp = datetime.datetime.now(datetime.timezone.utc).strftime('%Y%m%dT%H%M%SZ')
block = '''    location = /local-offers { return 301 /local-offers/; }
    location ^~ /local-offers/ {
        proxy_pass http://127.0.0.1:5183;
        proxy_set_header Host $host;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }
'''
original = site.read_text()
if original.count(block) != 1:
    raise RuntimeError('Expected scoped Local Offers route was not found exactly once; nothing changed')
backup = base / 'backups' / f'{stamp}-removal'
backup.mkdir(parents=True, mode=0o700)
shutil.copy2(site, backup / 'nginx.before-removal.conf')
site.write_text(original.replace(block, ''))
try:
    subprocess.run(['nginx', '-t'], check=True)
except Exception:
    site.write_text(original)
    raise
subprocess.run(['systemctl', 'reload', 'nginx'], check=True)
subprocess.run(['systemctl', 'disable', '--now', 'local-offers.service'], check=True)
unit = pathlib.Path('/etc/systemd/system/local-offers.service')
if unit.exists():
    shutil.move(str(unit), str(backup / 'local-offers.service.disabled'))
subprocess.run(['systemctl', 'daemon-reload'], check=True)
archive = pathlib.Path('/opt') / f'local-offers-removed-{stamp}'
if base.resolve() != pathlib.Path('/opt/local-offers') or archive.exists():
    raise RuntimeError('Unexpected archive target')
base.rename(archive)
print(f'Local Offers route and service removed. Rollback archive retained at {archive}.')
