"""Yerel emülatöre deneme hesapları ve tanımlar yazar (docs/test-rules.md).

Yalnız 127.0.0.1'e bağlanır. Şifreler deneme amaçlıdır, yalnız emülatörde geçerlidir.
"""

import json
import urllib.request

import rules_test as r

# Uygulamanın proje kimliği; istekler yine yalnız yerel emülatöre gider.
r.HOST = "127.0.0.1:8080"
r.ROOT = "projects/mobilders-app/databases/(default)/documents"
r.BASE = f"http://{r.HOST}/v1/{r.ROOT}"
AUTH = "http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1"
PASSWORD = "Deneme123!"
ACCOUNTS = [
    ("bulan@example.test", "Bulan Kisi", "user"),
    ("sahip@example.test", "Sahip Kisi", "user"),
    ("moderator@example.test", "Moderator Kisi", "moderator"),
]


def sign_up(email):
    body = json.dumps({"email": email, "password": PASSWORD, "returnSecureToken": True})
    req = urllib.request.Request(f"{AUTH}/accounts:signUp?key=fake", body.encode(),
                                 {"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=30) as res:
        return json.load(res)["localId"]


for email, name, role in ACCOUNTS:
    uid = sign_up(email)
    r.seed(f"users/{uid}", {"email": email, "displayName": name, "role": role,
                            "createdAt": r.ts()})
for cid, name, icon, order in [("cuzdan", "Cüzdan", "wallet", 1), ("anahtar", "Anahtar", "key", 2)]:
    r.seed(f"categories/{cid}", {"name": name, "icon": icon, "order": order, "isActive": True})
r.seed("districts/battalgazi", {"name": "Battalgazi", "isActive": True})
r.seed("drop_off_points/belediye", {"name": "Belediye Zabıta", "type": "municipality",
                                    "districtId": "battalgazi", "address": "Merkez",
                                    "isActive": True})
print("Tohum veri yazıldı.")
