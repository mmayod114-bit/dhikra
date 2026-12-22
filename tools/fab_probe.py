#!/usr/bin/env python3
"""Probe: Epic device-code login (no password) then test which Fab endpoints accept the token.
Prints only status codes and short non-secret snippets; never prints tokens."""
import base64, json, sys, time, urllib.request, urllib.parse, urllib.error

# public launcher client (the same one open-source Epic launchers use)
CID, CSEC = "34a02cf8f4414e29b15921876da36f9a", "daafbccc737745039dffe53d94fc76cf"
B = "Basic " + base64.b64encode(f"{CID}:{CSEC}".encode()).decode()
ACC = "https://account-public-service-prod.ol.epicgames.com/account/api/oauth/"

def req(url, data=None, headers=None, method=None):
    h = {"User-Agent": "UELauncher/11.0.1-14907503+++Portal+Release-Live Windows/10.0.19041.1.256.64bit"}
    h.update(headers or {})
    if data is not None and not isinstance(data, bytes):
        data = urllib.parse.urlencode(data).encode()
        h.setdefault("Content-Type", "application/x-www-form-urlencoded")
    try:
        r = urllib.request.urlopen(urllib.request.Request(url, data=data, headers=h, method=method), timeout=40)
        return r.status, r.read().decode("utf-8", "replace")
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode("utf-8", "replace")
    except Exception as e:
        return 0, str(e)

import os
import re
raw = os.environ.get("EPIC_AUTH_CODE", "")
m = re.findall(r"[0-9a-f]{32}", raw)
code = m[0] if m else raw.strip()
print("secret_len", len(raw), "hex32_found", bool(m))
if not code:
    print("NO_CODE: set secret EPIC_AUTH_CODE"); sys.exit(1)
s, t = req(ACC + "token", {"grant_type": "authorization_code", "code": code, "token_type": "eg1"}, {"Authorization": B})
print("authorization_code", s)
if s != 200:
    print(t[:300]); sys.exit(1)
tok = json.loads(t)
print("LOGIN_OK account_id_len", len(tok.get("account_id", "")))
H = {"Authorization": "bearer " + tok["access_token"]}
cands = [
    "https://www.fab.com/i/users/me/library/entitlements/search?count=5&sort_by=-added",
    "https://www.fab.com/i/users/me/library",
    "https://www.fab.com/i/users/context",
    "https://www.fab.com/i/listings/search?count=2&q=cave",
    "https://library-service.live.use1a.on.epicgames.com/library/api/public/items?includeMetadata=true&limit=5",
    "https://launcher-public-service-prod06.ol.epicgames.com/launcher/api/public/assets/Windows?label=Live",
]
for u in cands:
    s, t = req(u, headers=H)
    print("PROBE", s, u.split("?")[0], "|", t[:160].replace("\n", " "))
# exchange code -> try cookie login on fab
s, t = req(ACC + "exchange", headers=H)
print("exchange", s)
