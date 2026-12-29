"""Live regression check using an unused fictional number and an in-memory random password.
Never prints the test number, password, account ID or session cookies; removes only its own record.
"""
import http.cookiejar
import json
import secrets
import sqlite3
import urllib.error
import urllib.request

origin = 'https://freshlyfish.starlosoft.com'
base = origin + '/local-offers'
database = '/var/lib/local-offers/auth.sqlite'
with sqlite3.connect(database) as db:
    while True:
        phone = '000' + str(secrets.randbelow(10**7)).zfill(7)
        if not db.execute('SELECT 1 FROM phone_profiles WHERE phone=?', (phone,)).fetchone():
            break
password = secrets.token_urlsafe(24)
jar = http.cookiejar.CookieJar()
browser = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(jar))

def request(path, body=None):
    headers = {'Origin': origin, 'X-Local-Offers': '1', 'Content-Type': 'application/json'}
    req = urllib.request.Request(base + path, data=None if body is None else json.dumps(body).encode(), headers=headers)
    try:
        with browser.open(req, timeout=20) as response:
            return response.status, json.load(response)
    except urllib.error.HTTPError as error:
        return error.code, json.load(error)

owned_id = None
try:
    status, first = request('/api/auth/phone', {'phone': phone, 'password': password, 'role': 'customer'})
    assert status == 200 and first['role'] == 'customer'
    owned_id = first['user']['id']
    assert first['user']['passwordSet'] and not first['user']['phoneVerified']
    assert request('/api/auth/me')[1]['user']['id'] == owned_id
    assert request('/api/auth/logout', {})[0] == 200
    assert request('/api/auth/me')[0] == 401
    assert request('/api/auth/phone', {'phone': phone, 'password': secrets.token_urlsafe(24), 'role': 'customer'})[0] == 401
    status, returning = request('/api/auth/phone', {'phone': phone, 'password': password, 'role': 'owner'})
    assert status == 200 and returning['user']['id'] == owned_id and returning['role'] == 'owner'
    with sqlite3.connect(database) as db:
        row = db.execute('SELECT user_id,password_hash FROM phone_accounts WHERE phone=?', (phone,)).fetchone()
        assert row[0] == owned_id and row[1].startswith('scrypt$') and password not in row[1]
        assert db.execute('SELECT count(*) FROM phone_profiles WHERE phone=?', (phone,)).fetchone()[0] == 1
    assert request('/api/auth/logout', {})[0] == 200
    print(json.dumps({'passwordLogin': True, 'sameAccountAfterLogout': True, 'wrongPasswordRejected': True, 'hashedPasswordInSQLite': True}))
finally:
    if owned_id:
        with sqlite3.connect(database) as db:
            db.execute('PRAGMA foreign_keys=ON')
            # Restrict cleanup to the exact temporary identity created by this check.
            db.execute('DELETE FROM users WHERE id=? AND google_sub=? AND EXISTS (SELECT 1 FROM phone_profiles WHERE user_id=? AND phone=?)',
                       (owned_id, 'phone:' + owned_id, owned_id, phone))
