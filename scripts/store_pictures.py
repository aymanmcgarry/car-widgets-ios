"""Puts the pictures from store/ on the App Store page of the version that is being prepared. Needs the three ASC secrets.
store/<language>/1.jpg to 8.jpg are the store pictures, store/plan-monthly.jpg and store/plan-yearly.jpg are for the reviewer.
It replaces the pictures that are there. It never submits anything. Only Python itself and openssl, no packages."""
import base64, glob, hashlib, json, os, subprocess, sys, tempfile, time, urllib.error, urllib.request

APP, PLANS = "6854015466", {"plan-monthly": "6854018885", "plan-yearly": "6854017713"}
HOST = "https://api.appstoreconnect.apple.com/v1/"

def packed(data): return base64.urlsafe_b64encode(data).rstrip(b"=").decode()

def token():
    head = packed(json.dumps({"alg": "ES256", "kid": os.environ["ASC_KEY_ID"], "typ": "JWT"}).encode())
    now = int(time.time())
    body = packed(json.dumps({"iss": os.environ["ASC_ISSUER_ID"], "iat": now, "exp": now + 900, "aud": "appstoreconnect-v1"}).encode())
    with tempfile.NamedTemporaryFile("w") as key:  # readable by this user only, gone afterwards
        key.write(os.environ["ASC_KEY"].strip() + "\n"); key.flush()
        der = subprocess.run(["openssl", "dgst", "-sha256", "-sign", key.name], input=f"{head}.{body}".encode(), capture_output=True, check=True).stdout
    # openssl wraps the two numbers of the signature, Apple wants them plain: 32 bytes each.
    numbers, at = b"", 2
    for _ in range(2):
        size = der[at + 1]
        numbers += der[at + 2:at + 2 + size].lstrip(b"\0").rjust(32, b"\0")
        at += 2 + size
    return f"{head}.{body}.{packed(numbers)}"

def ask(method, path, data=None):
    """Apple sometimes gives no answer. Asking again is safe, except for POST: that would make a second one, so `again` starts that page over."""
    for left in ([0] if method == "POST" else [2, 1, 0]):
        try: return once(method, path, data)
        except (TimeoutError, ConnectionError, urllib.error.URLError):
            if not left: raise
            time.sleep(5)

def again(work):
    for left in [2, 1, 0]:
        try: return work()
        except (TimeoutError, ConnectionError, urllib.error.URLError) as error:
            if not left: raise
            print("no answer, starting this page over:", error); time.sleep(10)

def once(method, path, data):
    request = urllib.request.Request(path if path.startswith("https") else HOST + path, method=method,
        data=json.dumps({"data": data}).encode() if data else None,
        headers={"Authorization": "Bearer " + token(), "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(request, timeout=60) as answer: return json.loads(answer.read() or b"{}")
    except urllib.error.HTTPError as error:
        if method == "DELETE" and error.code == 404: return {}  # an earlier try did it
        if error.code >= 500: raise ConnectionError(f"{method}: {error.code}")
        details = [e.get("detail") for e in json.loads(error.read() or b"{}").get("errors", [])]
        sys.exit(f"{method} {path.split('?')[0]}: {error.code} {details}")

def link(kind, name, id): return {name: {"data": {"type": kind, "id": id}}}

def send(kind, file, owner):
    """Tells Apple about the file, sends it in the parts Apple asks for, and waits until Apple has read it."""
    data = open(file, "rb").read()
    made = ask("POST", kind, {"type": kind, "attributes": {"fileName": os.path.basename(file), "fileSize": len(data)}, "relationships": owner})["data"]
    for part in made["attributes"]["uploadOperations"]:
        piece = data[part["offset"]:part["offset"] + part["length"]]
        urllib.request.urlopen(urllib.request.Request(part["url"], method=part["method"], data=piece,
            headers={h["name"]: h["value"] for h in part["requestHeaders"]}), timeout=120).read()
    ask("PATCH", f"{kind}/{made['id']}", {"type": kind, "id": made["id"],
        "attributes": {"uploaded": True, "sourceFileChecksum": hashlib.md5(data).hexdigest()}})
    for _ in range(60):
        state = ask("GET", f"{kind}/{made['id']}")["data"]["attributes"]["assetDeliveryState"]
        if state["state"] == "COMPLETE": return print("sent", file)
        if state["state"] == "FAILED": sys.exit(f"{file}: {state['errors']}")
        time.sleep(3)
    sys.exit(f"{file}: Apple did not finish reading it")

if __name__ == "__main__":
    versions = ask("GET", f"apps/{APP}/appStoreVersions?filter[appStoreState]=PREPARE_FOR_SUBMISSION")["data"]
    if len(versions) != 1: sys.exit(f"{len(versions)} versions are being prepared, not one")
    pages = {p["attributes"]["locale"]: p["id"] for p in ask("GET", f"appStoreVersions/{versions[0]['id']}/appStoreVersionLocalizations")["data"]}
    def fill(folder):
        page, files = pages[os.path.basename(folder)], sorted(glob.glob(folder + "/*.jpg"))
        sets = {s["attributes"]["screenshotDisplayType"]: s["id"] for s in ask("GET", f"appStoreVersionLocalizations/{page}/appScreenshotSets")["data"]}
        group = sets.get("APP_IPHONE_67") or ask("POST", "appScreenshotSets", {"type": "appScreenshotSets",
            "attributes": {"screenshotDisplayType": "APP_IPHONE_67"},
            "relationships": link("appStoreVersionLocalizations", "appStoreVersionLocalization", page)})["data"]["id"]
        for old in ask("GET", f"appScreenshotSets/{group}/appScreenshots")["data"]: ask("DELETE", f"appScreenshots/{old['id']}")
        for file in files: send("appScreenshots", file, link("appScreenshotSets", "appScreenshotSet", group))
        there = len(ask("GET", f"appScreenshotSets/{group}/appScreenshots")["data"])
        if there != len(files): sys.exit(f"{folder}: {there} pictures at Apple, not {len(files)}")
    def show(name, plan):
        old = ask("GET", f"subscriptions/{plan}?include=appStoreReviewScreenshot").get("included", [])
        for picture in old: ask("DELETE", f"subscriptionAppStoreReviewScreenshots/{picture['id']}")
        send("subscriptionAppStoreReviewScreenshots", f"store/{name}.jpg", link("subscriptions", "subscription", plan))
    for folder in sorted(glob.glob("store/??-??")): again(lambda: fill(folder))
    for name, plan in PLANS.items():
        if os.path.exists(f"store/{name}.jpg"): again(lambda: show(name, plan))
