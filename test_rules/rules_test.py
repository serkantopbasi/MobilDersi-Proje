"""Firestore güvenlik kurallarının emülatör testi (docs/test-rules.md).

Yalnız yerel emülatöre bağlanır; canlı projeye dokunmaz. Ek paket gerekmez.

    firebase emulators:exec --only firestore --project demo-bulanvar \
        "python3 test_rules/rules_test.py"
"""

import base64
import datetime as dt
import json
import os
import sys
import time
import urllib.error
import urllib.request

HOST = os.environ.get("FIRESTORE_EMULATOR_HOST", "127.0.0.1:8080")
PROJECT = os.environ.get("GCLOUD_PROJECT", "demo-bulanvar")
if not PROJECT.startswith("demo-"):
    sys.exit("Yalnız demo- projesiyle çalıştırın (canlı veriye dokunmamak için).")
ROOT = f"projects/{PROJECT}/databases/(default)/documents"
BASE = f"http://{HOST}/v1/{ROOT}"

NOW = object()  # sunucu zamanı
DEL = object()  # alanı sil


def ts(days=0, minutes=0):
    t = dt.datetime.now(dt.timezone.utc) + dt.timedelta(days=days, minutes=minutes)
    return t


def enc(v):
    if v is None:
        return {"nullValue": None}
    if isinstance(v, bool):
        return {"booleanValue": v}
    if isinstance(v, int):
        return {"integerValue": str(v)}
    if isinstance(v, float):
        return {"doubleValue": v}
    if isinstance(v, str):
        return {"stringValue": v}
    if isinstance(v, dt.datetime):
        return {"timestampValue": v.strftime("%Y-%m-%dT%H:%M:%S.%fZ")}
    if isinstance(v, Geo):
        return {"geoPointValue": {"latitude": v.lat, "longitude": v.lng}}
    if isinstance(v, list):
        return {"arrayValue": {"values": [enc(x) for x in v]}}
    return {"mapValue": {"fields": {k: enc(x) for k, x in v.items()}}}


class Geo:
    def __init__(self, lat, lng):
        self.lat, self.lng = lat, lng


def token(uid):
    if uid is None:
        return None
    if uid == "owner":  # emülatörde kuralları atlar (tohum veri)
        return "owner"

    def b(d):
        return base64.urlsafe_b64encode(json.dumps(d).encode()).rstrip(b"=").decode()

    now = int(time.time())
    return b({"alg": "none", "typ": "JWT"}) + "." + b({
        "sub": uid, "user_id": uid, "email": f"{uid}@example.test",
        "aud": PROJECT, "iss": f"https://securetoken.google.com/{PROJECT}",
        "iat": now, "exp": now + 3600, "firebase": {},
    }) + "."


def call(method, url, uid, body=None):
    req = urllib.request.Request(url, method=method)
    if token(uid):
        req.add_header("Authorization", f"Bearer {token(uid)}")
    data = None
    if body is not None:
        data = json.dumps(body).encode()
        req.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(req, data, timeout=30) as r:
            return r.status, r.read().decode()
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode()


def write(kind, path, data=None):
    name = f"{ROOT}/{path}"
    if kind == "delete":
        return {"delete": name}
    fields, mask, transforms = {}, [], []
    for k, v in data.items():
        if v is NOW:
            transforms.append({"fieldPath": k, "setToServerValue": "REQUEST_TIME"})
        else:
            mask.append(k)
            if v is not DEL:
                fields[k] = enc(v)
    w = {"update": {"name": name, "fields": fields}}
    if transforms:
        w["updateTransforms"] = transforms
    if kind == "update":
        w["updateMask"] = {"fieldPaths": mask}
        w["currentDocument"] = {"exists": True}
    elif kind == "create":
        w["currentDocument"] = {"exists": False}
    return w


def create(path, data):
    return write("create", path, data)


def update(path, data):
    return write("update", path, data)


def delete(path):
    return write("delete", path)


def commit(uid, *writes):
    return call("POST", BASE + ":commit", uid, {"writes": list(writes)})


RESULTS = []


def check(name, expected, result):
    status, body = result
    ok = status == 200 if expected else status == 403
    # Olmayan belge okuması: kural izin verdi demektir.
    if expected and status == 404:
        ok = True
    RESULTS.append((name, ok))
    if not ok:
        print(f"  BAŞARISIZ {name}: HTTP {status} {body[:300]}")


def allow(name, uid, *writes):
    check(name, True, commit(uid, *writes))


def deny(name, uid, *writes):
    check(name, False, commit(uid, *writes))


def read(name, expected, uid, path):
    check(name, expected, call("GET", f"{BASE}/{path}", uid))


def seed(path, data):
    status, body = commit("owner", write("set", path, data))
    if status != 200:
        sys.exit(f"Tohum yazılamadı {path}: {body}")


# ---------------------------------------------------------------- tohum veri
def user(uid, role="user", **extra):
    seed(f"users/{uid}", {"email": f"{uid}@example.test", "displayName": "Test Kisi",
                          "role": role, "createdAt": ts(), **extra})


def item(iid, owner="finder", status="active", kind="found", **extra):
    d = {"type": kind, "status": status, "title": "Siyah cuzdan",
         "description": "Carsida bulunan siyah cuzdan.", "categoryId": "cuzdan",
         "categoryName": "Cuzdan", "districtId": "kale", "districtName": "Kale",
         "eventDate": ts(-2), "keywords": ["siyah"], "photoCount": 0,
         "reportCount": 0, "expiresAt": ts(30), "createdBy": owner,
         "createdAt": ts(-1), "updatedAt": ts(-1)}
    d.update(extra)
    seed(f"items/{iid}", d)


def audit(actor, role, action, collection, target):
    return create(f"audit_logs/log{len(RESULTS)}_{time.time_ns()}", {
        "actorId": actor, "actorRole": role, "action": action,
        "targetCollection": collection, "targetId": target,
        "before": {}, "after": {"title": "x"}, "createdAt": NOW})


def setup():
    call("DELETE", f"http://{HOST}/emulator/v1/{ROOT}", "owner")
    user("admin", "admin")
    user("mod", "moderator")
    user("finder")
    user("owner1", phone="05320000001", phoneVisible=True)
    user("other")
    user("viewer", "viewer")
    user("blocked", isBlocked=True)
    seed("categories/cuzdan", {"name": "Cuzdan", "icon": "wallet", "order": 1, "isActive": True})
    seed("districts/kale", {"name": "Kale", "isActive": True})
    seed("drop_off_points/p1", {"name": "Belediye", "type": "municipality",
                                "districtId": "kale", "address": "Merkez adres", "isActive": True})


def new_item(uid, **extra):
    d = {"type": "found", "status": "pending", "title": "Siyah cuzdan",
         "description": "Carsida bulunan siyah cuzdan.", "categoryId": "cuzdan",
         "categoryName": "Cuzdan", "districtId": "kale", "districtName": "Kale",
         "eventDate": ts(-2), "keywords": ["siyah"], "photoCount": 0, "reportCount": 0,
         "expiresAt": ts(60), "createdBy": uid, "createdAt": NOW, "updatedAt": NOW}
    d.update(extra)
    return d


# ---------------------------------------------------------------- senaryolar
def users_rules():
    read("kullanıcı kendi profilini okur", True, "finder", "users/finder")
    read("kullanıcı başkasının profilini okuyamaz", False, "finder", "users/owner1")
    read("moderatör profil okur", True, "mod", "users/finder")
    read("misafir profil okuyamaz", False, None, "users/finder")
    base = {"email": "new@example.test", "displayName": "Yeni Kisi", "createdAt": NOW}
    deny("kayıtta admin rolü alınamaz", "new", create("users/new", {**base, "role": "admin"}))
    allow("kayıt user rolüyle", "new", create("users/new", {**base, "role": "user"}))
    deny("kullanıcı kendi rolünü yükseltemez", "finder",
         update("users/finder", {"role": "admin", "updatedAt": NOW}))
    deny("yönetici kendi rolünü değiştiremez", "admin",
         update("users/admin", {"role": "user", "updatedAt": NOW}))
    allow("yönetici rol atar + günlük", "admin",
          update("users/other", {"role": "moderator", "updatedAt": NOW}),
          audit("admin", "admin", "user.role_change", "users", "other"))
    user("other")
    deny("moderatör rol atayamaz", "mod",
         update("users/other", {"role": "admin", "updatedAt": NOW}))


def audit_rules():
    allow("moderatör kendi eylemini yazar", "mod",
          audit("mod", "moderator", "item.approve", "items", "x"))
    deny("moderatör yönetim eylemi yazamaz", "mod",
         audit("mod", "moderator", "user.block", "users", "x"))
    deny("kullanıcı günlük yazamaz", "finder",
         audit("finder", "user", "item.approve", "items", "x"))
    deny("başkası adına günlük yazılamaz", "mod",
         audit("admin", "admin", "item.approve", "items", "x"))
    allow("admin tanım eylemi yazar", "admin",
          audit("admin", "admin", "reference.update", "categories", "cuzdan"))
    seed("audit_logs/a1", {"actorId": "admin", "action": "user.block"})
    read("admin günlük okur", True, "admin", "audit_logs/a1")
    read("moderatör günlük okur", True, "mod", "audit_logs/a1")
    read("kullanıcı günlük okuyamaz", False, "finder", "audit_logs/a1")
    deny("günlük değiştirilemez", "admin", update("audit_logs/a1", {"action": "x"}))
    deny("günlük silinemez", "admin", delete("audit_logs/a1"))


def item_rules():
    allow("kullanıcı ilan açar", "finder", create("items/n1", new_item("finder")))
    deny("viewer ilan açamaz", "viewer", create("items/n2", new_item("viewer")))
    deny("engelli ilan açamaz", "blocked", create("items/n3", new_item("blocked")))
    deny("başkası adına ilan açılamaz", "other", create("items/n4", new_item("finder")))
    deny("doğrudan yayında ilan açılamaz", "finder",
         create("items/n5", new_item("finder", status="active")))
    read("misafir bekleyen ilanı okuyamaz", False, None, "items/n1")
    read("sahibi bekleyen ilanını okur", True, "finder", "items/n1")
    deny("sahibi kendi ilanını onaylayamaz", "finder",
         update("items/n1", {"status": "active", "updatedAt": NOW}))
    allow("moderatör onaylar + günlük", "mod",
          update("items/n1", {"status": "active", "expiresAt": ts(60),
                              "reviewedBy": "mod", "updatedAt": NOW}),
          audit("mod", "moderator", "item.approve", "items", "n1"))
    read("misafir yayındaki ilanı okur", True, None, "items/n1")
    deny("süresi dolmamış ilan yenilenemez", "finder",
         update("items/n1", {"status": "pending", "updatedAt": NOW}))
    item("old", expiresAt=ts(-1))
    deny("başkası süresi dolmuş ilanı yenileyemez", "other",
         update("items/old", {"status": "pending", "updatedAt": NOW}))
    deny("yenileme süreyi kendisi uzatamaz", "finder",
         update("items/old", {"status": "pending", "expiresAt": ts(60), "updatedAt": NOW}))
    allow("sahibi süresi dolan ilanı yeniden onaya gönderir", "finder",
          update("items/old", {"status": "pending", "updatedAt": NOW}))
    allow("konumlu ilan açılır", "finder",
          create("items/g1", new_item("finder", location=Geo(38.355, 38.309))))
    deny("Türkiye dışı konum reddedilir", "finder",
         create("items/g2", new_item("finder", location=Geo(51.5, -0.12))))
    allow("sahibi bekleyen ilanı düzenler", "finder",
          update("items/g1", {"title": "Kahverengi cuzdan", "status": "pending", "updatedAt": NOW}))
    allow("moderatör gerekçeyle reddeder + günlük", "mod",
          update("items/g1", {"status": "rejected", "rejectionReason": "Eksik bilgi",
                              "reviewedBy": "mod", "updatedAt": NOW}),
          audit("mod", "moderator", "item.reject", "items", "g1"))
    allow("sahibi reddedilen ilanı siler", "finder", delete("items/g1"))
    item("c1")
    allow("sahibi yayındaki ilanı kapatır", "finder",
          update("items/c1", {"status": "closed", "updatedAt": NOW}))


def claim_flow():
    item("f1")
    claim = {"itemId": "f1", "itemTitle": "Siyah cuzdan", "itemOwnerId": "finder",
             "claimantId": "owner1", "claimantName": "Test Kisi",
             "evidence": "Icinde mavi anahtarlik var.", "status": "pending",
             "createdAt": NOW, "updatedAt": NOW}
    deny("viewer talep açamaz", "viewer",
         create("claims/f1_viewer", {**claim, "claimantId": "viewer"}))
    allow("talep açılır", "owner1", create("claims/f1_owner1", claim))
    read("üçüncü kişi talebi okuyamaz", False, "other", "claims/f1_owner1")
    allow("bulan not yazar", "finder",
          update("claims/f1_owner1", {"finderNote": "Uygun gorunuyor", "updatedAt": NOW}))
    deny("bulan karar veremez", "finder",
         update("claims/f1_owner1", {"status": "approved", "decidedBy": "finder", "updatedAt": NOW}))
    deny("sohbet onaydan önce açılamaz", "owner1", *chat("f1_owner1", "owner1"))
    handover = {"claimId": "f1_owner1", "itemId": "f1", "itemTitle": "Siyah cuzdan",
                "finderId": "finder", "ownerId": "owner1",
                "participants": ["finder", "owner1"], "status": "planning",
                "directApproved": False, "finderConfirmed": False,
                "ownerConfirmed": False, "createdAt": NOW, "updatedAt": NOW}
    allow("talep onayı: talep + ilan + teslim + günlük (tek batch)", "mod",
          update("claims/f1_owner1", {"status": "approved", "decidedBy": "mod", "updatedAt": NOW}),
          update("items/f1", {"status": "matched", "matchedClaimId": "f1_owner1", "updatedAt": NOW}),
          create("handovers/f1_owner1", handover),
          audit("mod", "moderator", "claim.approve", "claims", "f1_owner1"))


def chat(cid, sender, first=True):
    peer = "finder" if sender == "owner1" else "owner1"
    return (
        create(f"conversations/{cid}", {
            "claimId": cid, "itemId": "f1", "itemTitle": "Siyah cuzdan",
            "participantIds": ["finder", "owner1"], "lastMessage": "Merhaba",
            "lastMessageAt": NOW, "lastSenderId": sender,
            "unreadCount": {sender: 0, peer: 1}, "readAt": {sender: ts()},
            "createdAt": NOW}),
        create(f"conversations/{cid}/messages/m1", {
            "senderId": sender, "type": "text", "text": "Merhaba", "createdAt": NOW}),
    )


def chat_rules():
    name = f"{ROOT}/conversations/f1_owner1"
    conv, msg = chat("f1_owner1", "owner1")
    # readAt.{uid} sunucu zamanı olmalı.
    del conv["update"]["fields"]["readAt"]
    conv["updateTransforms"].append(
        {"fieldPath": "readAt.owner1", "setToServerValue": "REQUEST_TIME"})
    conv["update"]["name"] = name
    allow("onaylı talepte sohbet açılır", "owner1", conv, msg)
    read("üçüncü kişi mesaj okuyamaz", False, "other", "conversations/f1_owner1/messages/m1")
    read("moderatör mesaj okuyamaz", False, "mod", "conversations/f1_owner1/messages/m1")
    deny("mesaj değiştirilemez", "owner1",
         update("conversations/f1_owner1/messages/m1", {"text": "x"}))


def contact_rules():
    path = "handovers/f1_owner1/contacts/owner1"
    data = {"phone": "05320000001", "updatedAt": NOW}
    deny("profildekinden farklı numara yazılamaz", "owner1",
         write("set", path, {"phone": "05329999999", "updatedAt": NOW}))
    deny("izni kapalı kullanıcı paylaşamaz", "finder",
         write("set", "handovers/f1_owner1/contacts/finder",
               {"phone": "05320000002", "updatedAt": NOW}))
    deny("katılımcı olmayan yazamaz", "other",
         write("set", "handovers/f1_owner1/contacts/other", data))
    read("paylaşım yokken karşı taraf boş okur", True, "finder", path)
    allow("izinli kullanıcı numarasını paylaşır", "owner1", write("set", path, data))
    read("karşı taraf numarayı okur", True, "finder", path)
    read("moderatör numara okuyamaz", False, "mod", path)
    read("üçüncü kişi numara okuyamaz", False, "other", path)
    user("owner1", phone="05320000001", phoneVisible=False)
    read("izin kapatılınca karşı taraf okuyamaz", False, "finder", path)
    read("sahibi kendi paylaşımını okur", True, "owner1", path)
    user("owner1", phone="05320000001", phoneVisible=True)


def handover_flow():
    h = "handovers/f1_owner1"
    deny("üçüncü kişi plan yapamaz", "other", update(h, plan()))
    allow("taraf teslim noktasıyla plan yapar", "finder", update(h, plan()))
    deny("onaylar tamamlanmadan kapatılamaz", "mod", *complete())
    live = {"uid": "finder", "location": Geo(38.35, 38.31), "accuracy": 10,
            "startedAt": NOW, "expiresAt": ts(minutes=30), "updatedAt": NOW}
    allow("canlı konum paylaşılır", "finder", create(f"{h}/live_locations/finder", live))
    read("karşı taraf canlı konumu görür", True, "owner1", f"{h}/live_locations/finder")
    read("moderatör canlı konumu göremez", False, "mod", f"{h}/live_locations/finder")
    deny("taraf diğerinin yerine onaylayamaz", "finder",
         update(h, {"ownerConfirmed": True, "updatedAt": NOW}))
    allow("bulan onaylar", "finder", update(h, {"finderConfirmed": True, "updatedAt": NOW}))
    allow("sahibi onaylar", "owner1", update(h, {"ownerConfirmed": True, "updatedAt": NOW}))
    allow("teslim kapanışı: teslim + ilan + günlük (tek batch)", "mod", *complete(),
          audit("mod", "moderator", "handover.complete", "handovers", "f1_owner1"))
    read("teslim bitince telefon okunamaz", False, "finder", f"{h}/contacts/owner1")
    deny("teslim bitince mesaj yazılamaz", "finder",
         create("conversations/f1_owner1/messages/m2",
                {"senderId": "finder", "type": "text", "text": "x", "createdAt": NOW}))


def plan():
    return {"method": "drop_off", "dropOffPointId": "p1", "dropOffPointName": "Belediye",
            "scheduledAt": ts(2), "status": "scheduled", "directApproved": False,
            "finderConfirmed": False, "ownerConfirmed": False, "updatedAt": NOW}


def complete():
    return (
        update("handovers/f1_owner1", {"status": "completed", "completedBy": "mod",
                                       "completedAt": NOW, "updatedAt": NOW}),
        update("items/f1", {"status": "returned", "location": DEL, "updatedAt": NOW}),
        delete("handovers/f1_owner1/live_locations/finder"),
        delete("handovers/f1_owner1/live_locations/owner1"),
    )


def cancel_flow():
    item("f2", status="matched", matchedClaimId="f2_owner1")
    seed("claims/f2_owner1", {"itemId": "f2", "itemOwnerId": "finder",
                              "claimantId": "owner1", "status": "approved"})
    seed("handovers/f2_owner1", {"itemId": "f2", "participants": ["finder", "owner1"],
                                 "finderId": "finder", "ownerId": "owner1",
                                 "status": "planning"})
    allow("teslim iptali: teslim + ilan + talep + günlük", "mod",
          update("handovers/f2_owner1", {"status": "cancelled", "updatedAt": NOW}),
          update("items/f2", {"status": "active", "updatedAt": NOW}),
          delete("handovers/f2_owner1/live_locations/finder"),
          delete("handovers/f2_owner1/live_locations/owner1"),
          update("claims/f2_owner1", {"status": "rejected", "decisionNote": "Uyusmadi",
                                      "decidedBy": "mod", "updatedAt": NOW}),
          audit("mod", "moderator", "handover.cancel", "handovers", "f2_owner1"))


def report_rules():
    item("r1")
    for i, uid in enumerate(["owner1", "other", "mod"], start=1):
        allow(f"{i}. şikayet", uid,
              create(f"reports/r1_{uid}", {"itemId": "r1", "itemTitle": "Siyah cuzdan",
                                           "reason": "fake", "status": "open",
                                           "createdBy": uid, "createdAt": NOW}),
              update("items/r1", {"reportCount": i,
                                  "status": "under_review" if i == 3 else "active",
                                  "updatedAt": NOW}))
    read("eşikte ilan yayından kalkar", False, None, "items/r1")
    allow("moderatör kaldırır: ilan + şikayet + günlük", "mod",
          update("items/r1", {"status": "removed", "reviewedBy": "mod", "updatedAt": NOW}),
          update("reports/r1_other", {"status": "upheld", "reviewedBy": "mod", "updatedAt": NOW}),
          audit("mod", "moderator", "report.uphold", "items", "r1"))


def config_rules():
    settings = {"itemValidityDays": 60, "maxPendingItemsPerUser": 5, "matchMinScore": 60,
                "reportThreshold": 3, "updatedBy": "admin", "updatedAt": NOW}
    allow("admin ayar yazar + günlük", "admin", write("set", "app_settings/global", settings),
          audit("admin", "admin", "settings.update", "app_settings", "global"))
    deny("kullanıcı ayar yazamaz", "finder",
         write("set", "app_settings/global", {**settings, "updatedBy": "finder"}))
    read("misafir ilçe okur", True, None, "districts/kale")
    deny("moderatör kategori yazamaz", "mod",
         write("set", "categories/yeni", {"name": "Yeni", "icon": "x", "order": 2, "isActive": True}))
    allow("moderatör teslim noktası yazar + günlük", "mod",
          write("set", "drop_off_points/p2", {"name": "Zabita", "type": "police",
                                              "districtId": "kale", "address": "Merkez adres",
                                              "isActive": True}),
          audit("mod", "moderator", "drop_off_point.create", "drop_off_points", "p2"))
    deny("tanımsız koleksiyon kapalı", "admin", create("favorites/x", {"a": 1}))


def other_rules():
    item("p1x", status="pending")
    photo = {"itemId": "p1x", "order": 0, "inlineData": "aGVsbG8=", "sizeBytes": 5,
             "createdBy": "finder", "createdAt": NOW}
    allow("sahibi fotoğraf ekler", "finder", create("item_photos/p1x_0", photo))
    read("misafir bekleyen ilanın fotoğrafını göremez", False, None, "item_photos/p1x_0")
    deny("başkası fotoğraf ekleyemez", "other",
         create("item_photos/p1x_1", {**photo, "order": 1, "createdBy": "other"}))
    deny("dördüncü fotoğraf yok", "finder",
         create("item_photos/p1x_3", {**photo, "order": 3}))

    item("l1", owner="owner1", kind="lost")
    item("m1")
    match = {"lostItemId": "l1", "foundItemId": "m1", "lostOwnerId": "owner1",
             "foundOwnerId": "finder", "lostTitle": "Siyah cuzdan", "foundTitle": "Siyah cuzdan",
             "score": 90, "reasons": ["category"], "status": "suggested",
             "createdAt": NOW, "updatedAt": NOW}
    deny("kullanıcı eşleşme yazamaz", "owner1", create("matches/l1_m1", match))
    allow("moderatör eşleşme yazar", "mod", create("matches/l1_m1", match))
    read("kayıp sahibi eşleşmeyi okur", True, "owner1", "matches/l1_m1")
    allow("moderatör eşleşmeyi onaylar + günlük", "mod",
          update("matches/l1_m1", {"status": "confirmed", "reviewedBy": "mod", "updatedAt": NOW}),
          audit("mod", "moderator", "match.confirm", "matches", "l1_m1"))

    seed("handovers/d1", {"participants": ["finder", "owner1"], "finderId": "finder",
                          "ownerId": "owner1", "status": "planning", "itemId": "m1"})
    direct = {"method": "direct", "scheduledAt": ts(2), "status": "scheduled",
              "directApproved": False, "finderConfirmed": False, "ownerConfirmed": False,
              "updatedAt": NOW}
    allow("doğrudan buluşma planlanır", "owner1", update("handovers/d1", direct))
    deny("taraf buluşmayı kendisi onaylayamaz", "owner1",
         update("handovers/d1", {"directApproved": True, "updatedAt": NOW}))
    allow("moderatör buluşmayı onaylar + günlük", "mod",
          update("handovers/d1", {"directApproved": True, "updatedAt": NOW}),
          audit("mod", "moderator", "handover.approve_direct", "handovers", "d1"))

    allow("kullanıcı profilini günceller", "other",
          update("users/other", {"displayName": "Yeni Ad", "phone": "05321112233",
                                 "phoneVisible": True, "districtId": "kale", "updatedAt": NOW}))
    deny("viewer profil düzenleyemez", "viewer",
         update("users/viewer", {"displayName": "Yeni Ad", "updatedAt": NOW}))
    allow("bildirim durumu yalnız sahibine", "other",
          write("set", "notification_state/other", {"readIds": ["a"], "updatedAt": NOW}))
    read("başkasının bildirim durumu okunamaz", False, "admin", "notification_state/other")
    roles = {"screens": ["home", "items"], "updatedBy": "admin", "updatedAt": NOW}
    allow("admin rol menüsü yazar + günlük", "admin",
          write("set", "role_permissions/viewer", roles),
          audit("admin", "admin", "role.update", "role_permissions", "viewer"))


def favorite_rules():
    def fav(uid, iid):
        return {"userId": uid, "itemId": iid, "createdAt": NOW}

    item("fv1")
    item("fv2", status="pending")
    allow("favori eklenir", "other", create("favorites/other_fv1", fav("other", "fv1")))
    read("sahibi favorisini okur", True, "other", "favorites/other_fv1")
    read("başkası favoriyi okuyamaz", False, "admin", "favorites/other_fv1")
    deny("başkası adına favori eklenemez", "finder",
         create("favorites/owner1_fv1", fav("owner1", "fv1")))
    deny("kimlik bileşik olmalı", "other", create("favorites/x", fav("other", "fv1")))
    deny("yayında olmayan ilan eklenemez", "other",
         create("favorites/other_fv2", fav("other", "fv2")))
    deny("olmayan ilan eklenemez", "other",
         create("favorites/other_yok", fav("other", "yok")))
    deny("viewer favori ekleyemez", "viewer",
         create("favorites/viewer_fv1", fav("viewer", "fv1")))
    deny("engelli favori ekleyemez", "blocked",
         create("favorites/blocked_fv1", fav("blocked", "fv1")))
    deny("başkası favoriyi silemez", "finder", delete("favorites/other_fv1"))
    allow("sahibi favorisini siler", "other", delete("favorites/other_fv1"))


def seed_point_rules():
    # seedDefaults'un ikinci toplu yazımı: 4 pasif teslim noktası + günlük.
    for d in ("battalgazi", "yesilyurt"):
        seed(f"districts/{d}", {"name": d, "isActive": True})
    points = [create(f"drop_off_points/{i}", {
        "name": "Teslim noktasi", "type": t, "districtId": d, "address": "Merkez adres",
        "phone": "0422 322 00 50", "isActive": False})
        for i, t, d in (("a", "municipality", "battalgazi"), ("b", "municipality", "yesilyurt"),
                        ("c", "municipality", "yesilyurt"), ("d", "transport", "yesilyurt"))]
    allow("admin varsayılan teslim noktaları + günlük", "admin", *points,
          audit("admin", "admin", "reference.seed", "reference", "defaults"))
    # Mahalleler 400'lük parçalarla, 13 ilçeye yayılmış olarak yazılır.
    districts = [f"d{i}" for i in range(13)]
    for d in districts:
        seed(f"districts/{d}", {"name": d, "isActive": True})
    allow("400 mahalle tek toplu işlemde", "admin",
          *[create(f"neighborhoods/n{i}", {"name": "Mahalle", "districtId": districts[i % 13],
                                           "isActive": True}) for i in range(400)],
          audit("admin", "admin", "reference.seed", "reference", "defaults"))


def remove_rules():
    def gone(reason="Kurala aykiri ilan", by="mod"):
        return {"status": "removed", "rejectionReason": reason, "reviewedBy": by,
                "updatedAt": NOW}

    item("rm1")
    item("rm2", status="pending")
    deny("sahibi ilanını kaldırılmış yapamaz", "finder", update("items/rm1", gone(by="finder")))
    deny("kullanıcı ilan kaldıramaz", "other", update("items/rm1", gone(by="other")))
    deny("gerekçesiz kaldırılamaz", "mod",
         update("items/rm1", {"status": "removed", "reviewedBy": "mod", "updatedAt": NOW}))
    deny("kısa gerekçe reddedilir", "mod", update("items/rm1", gone(reason="ab")))
    deny("bekleyen ilan kaldırılamaz", "mod", update("items/rm2", gone()))
    deny("kaldırırken içerik değişemez", "mod",
         update("items/rm1", {**gone(), "title": "Baska baslik"}))
    allow("moderatör gerekçeyle kaldırır + günlük", "mod",
          update("items/rm1", gone()),
          audit("mod", "moderator", "item.remove", "items", "rm1"))
    read("kaldırılan ilan misafire kapalı", False, None, "items/rm1")
    read("sahibi kaldırılan ilanını okur", True, "finder", "items/rm1")
    deny("sahibi kaldırılan ilanı geri gönderemez", "finder",
         update("items/rm1", {"status": "pending", "updatedAt": NOW}))


def chat_report_rules():
    cid, conv = "f1_owner1", "conversations/f1_owner1"
    msg = f"{conv}/messages/m1"

    def report(uid, **extra):
        return create(f"chat_reports/{cid}_{uid}", {
            "claimId": cid, "itemTitle": "Siyah cuzdan", "reason": "harassment",
            "status": "open", "createdBy": uid, "createdAt": NOW, **extra})

    flag = update(conv, {"reported": True})
    closed = {"status": "closed", "reviewedBy": "mod", "updatedAt": NOW}
    deny("üçüncü kişi sohbet şikayet edemez", "other", report("other"), flag)
    deny("işaretsiz şikayet yazılamaz", "owner1", report("owner1"))
    deny("şikayetsiz işaretlenemez", "owner1", flag)
    deny("moderatör sohbeti işaretleyemez", "mod", flag)
    deny("geçersiz sebep", "owner1", report("owner1", reason="x"), flag)
    read("şikayetsiz sohbet moderatöre kapalı", False, "mod", conv)
    allow("katılımcı şikayet eder", "owner1", report("owner1"), flag)
    read("moderatör şikayet edilen sohbeti okur", True, "mod", conv)
    read("moderatör mesajı okur", True, "mod", msg)
    read("üçüncü kişi yine okuyamaz", False, "other", msg)
    deny("moderatör mesaj yazamaz", "mod",
         create(f"{conv}/messages/m9", {"senderId": "mod", "type": "text",
                                        "text": "x", "createdAt": NOW}))
    deny("aynı kişi ikinci kez şikayet edemez", "owner1", report("owner1"), flag)
    allow("karşı taraf da şikayet eder", "finder", report("finder"), flag)
    deny("katılımcı işareti kaldıramaz", "finder", update(conv, {"reported": False}))
    deny("katılımcı şikayeti kapatamaz", "owner1",
         update(f"chat_reports/{cid}_owner1", {**closed, "reviewedBy": "owner1"}))
    read("şikayet eden kendi kaydına bakar", True, "owner1", f"chat_reports/{cid}_owner1")
    read("başkasının kaydı kapalı", False, "other", f"chat_reports/{cid}_owner1")
    allow("moderatör sonuçlandırır + günlük", "mod",
          update(f"chat_reports/{cid}_owner1", closed),
          update(f"chat_reports/{cid}_finder", closed),
          update(conv, {"reported": False}),
          audit("mod", "moderator", "chat_report.close", "conversations", cid))
    read("sonuçlanınca sohbet kapanır", False, "mod", conv)
    read("sonuçlanınca mesaj kapanır", False, "mod", msg)
    read("katılımcı okumayı sürdürür", True, "owner1", msg)
    # Uygulamanın sorguları: kural değişikliği listeyi bozmamalı.
    mine = {"structuredQuery": {"from": [{"collectionId": "conversations"}], "where": {
        "fieldFilter": {"field": {"fieldPath": "participantIds"}, "op": "ARRAY_CONTAINS",
                        "value": {"stringValue": "owner1"}}}}}
    check("katılımcı konuşma listesini sorgular", True,
          call("POST", BASE + ":runQuery", "owner1", mine))
    everything = {"structuredQuery": {"from": [{"collectionId": "conversations"}]}}
    check("moderatör tüm konuşmaları tarayamaz", False,
          call("POST", BASE + ":runQuery", "mod", everything))
    read("katılımcı mesajları listeler", True, "owner1", f"{conv}/messages")


def privacy_rules():
    spot = Geo(38.35, 38.31)
    item("pv1", location=spot)
    deny("kapatırken konum değiştirilemez", "finder",
         update("items/pv1", {"status": "closed", "location": Geo(38.4, 38.3), "updatedAt": NOW}))
    allow("kapatırken konum silinir", "finder",
          update("items/pv1", {"status": "closed", "location": DEL, "updatedAt": NOW}))
    item("pv2", location=spot)
    allow("kaldırırken konum silinir + günlük", "mod",
          update("items/pv2", {"status": "removed", "rejectionReason": "Kurala aykiri",
                               "location": DEL, "reviewedBy": "mod", "updatedAt": NOW}),
          audit("mod", "moderator", "item.remove", "items", "pv2"))
    item("pv3", location=spot, status="under_review", reportCount=3)
    allow("şikayetle kaldırmada konum silinir + günlük", "mod",
          update("items/pv3", {"status": "removed", "location": DEL,
                               "reviewedBy": "mod", "updatedAt": NOW}),
          audit("mod", "moderator", "report.uphold", "items", "pv3"))
    item("pv4", status="matched", matchedClaimId="pv4_owner1", location=spot)
    seed("claims/pv4_owner1", {"itemId": "pv4", "itemOwnerId": "finder",
                               "claimantId": "owner1", "status": "approved"})
    h = "handovers/pv4_owner1"
    seed(h, {"itemId": "pv4", "participants": ["finder", "owner1"], "finderId": "finder",
             "ownerId": "owner1", "status": "scheduled"})
    deny("teslim iptalinde ilan konumu silinemez", "mod",
         update(h, {"status": "cancelled", "updatedAt": NOW}),
         update("items/pv4", {"status": "active", "location": DEL, "updatedAt": NOW}))
    live = {"uid": "finder", "location": spot, "accuracy": 10, "startedAt": ts(minutes=-5),
            "expiresAt": ts(minutes=30), "updatedAt": ts(minutes=-5)}
    doc = f"{h}/live_locations/finder"
    read("olmayan paylaşım boş okunur", True, "owner1", doc)
    seed(doc, live)
    read("süren paylaşım okunur", True, "owner1", doc)
    deny("karşı taraf süren paylaşımı silemez", "owner1", delete(doc))
    deny("üçüncü kişi silemez", "other", delete(doc))
    seed(doc, {**live, "expiresAt": ts(minutes=-1)})
    read("süresi dolan paylaşım karşı tarafa kapalı", False, "owner1", doc)
    read("sahibi süresi dolan belgesini okur", True, "finder", doc)
    allow("karşı taraf süresi dolan artığı siler", "owner1", delete(doc))
    seed(doc, live)
    seed(h, {"itemId": "pv4", "participants": ["finder", "owner1"], "status": "cancelled"})
    read("teslim kapanınca karşı taraf okuyamaz", False, "owner1", doc)
    allow("moderatör kapanışta siler", "mod", delete(doc))


def account_rules():
    user("leaver")
    user("banned", isBlocked=True)
    seed("favorites/leaver_x", {"userId": "leaver", "itemId": "x"})
    seed("notification_state/leaver", {"readIds": []})
    item("ac1", owner="leaver", status="closed")
    seed("item_photos/ac1_0", {"itemId": "ac1", "createdBy": "leaver"})
    item("ac2", owner="leaver")
    seed("item_photos/ac2_0", {"itemId": "ac2", "createdBy": "leaver"})
    deny("yayındaki ilanın fotoğrafı silinemez", "leaver", delete("item_photos/ac2_0"))
    allow("kapalı ilanın fotoğrafını sahibi siler", "leaver", delete("item_photos/ac1_0"))
    deny("başkasının profili silinemez", "other", delete("users/leaver"))
    deny("moderatör kendi profilini silemez", "mod", delete("users/mod"))
    deny("engelli kullanıcı profilini silemez", "banned", delete("users/banned"))
    deny("başkasının bildirim durumu silinemez", "other", delete("notification_state/leaver"))
    allow("favorisini siler", "leaver", delete("favorites/leaver_x"))
    allow("bildirim durumunu siler", "leaver", delete("notification_state/leaver"))
    allow("kendi profilini siler", "leaver", delete("users/leaver"))


def code_rules():
    h = "handovers/kd_owner1"
    seed(h, {"itemId": "kd", "participants": ["finder", "owner1"], "finderId": "finder",
             "ownerId": "owner1", "status": "scheduled", "method": "direct",
             "finderConfirmed": False, "ownerConfirmed": False})
    doc = f"{h}/codes/receipt"
    body = {"code": "482913", "createdAt": NOW}
    ok = {"finderConfirmed": True, "updatedAt": NOW}
    deny("kod yokken bulan onaylayamaz", "finder", update(h, {**ok, "receiptCode": "482913"}))
    deny("bulan kod oluşturamaz", "finder", create(doc, body))
    deny("biçimsiz kod reddedilir", "owner1", create(doc, {**body, "code": "12"}))
    allow("sahibi kod oluşturur", "owner1", create(doc, body))
    read("sahibi kodu okur", True, "owner1", doc)
    read("bulan kodu okuyamaz", False, "finder", doc)
    read("moderatör kodu okuyamaz", False, "mod", doc)
    deny("kod değiştirilemez", "owner1", update(doc, {"code": "111111"}))
    deny("kodsuz onay reddedilir", "finder", update(h, ok))
    deny("yanlış kod reddedilir", "finder", update(h, {**ok, "receiptCode": "000000"}))
    allow("doğru kodla onaylanır", "finder", update(h, {**ok, "receiptCode": "482913"}))


def search_rules():
    doc = "saved_searches/finder"
    ok = {"entries": [{"type": "found"}], "updatedAt": NOW}
    allow("sahibi arama kaydeder", "finder", write("set", doc, ok))
    read("sahibi okur", True, "finder", doc)
    read("başkası okuyamaz", False, "other", doc)
    deny("başkası yazamaz", "other", write("set", doc, ok))
    deny("5'ten fazla arama yazılamaz", "finder",
         write("set", doc, {**ok, "entries": [{"type": "found"}] * 6}))
    deny("fazla alan reddedilir", "finder", write("set", doc, {**ok, "x": 1}))
    allow("sahibi siler", "finder", delete(doc))


def main():
    setup()
    for scenario in (users_rules, audit_rules, item_rules, claim_flow, chat_rules,
                     chat_report_rules,
                     contact_rules, handover_flow, cancel_flow, report_rules, config_rules,
                     other_rules, favorite_rules, seed_point_rules,
                     remove_rules, privacy_rules, account_rules,
                     code_rules, search_rules):
        scenario()
    failed = [n for n, ok in RESULTS if not ok]
    print(f"Kural testi: {len(RESULTS) - len(failed)}/{len(RESULTS)} geçti")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
