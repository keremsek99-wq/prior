"""Print certificate types and names visible to the API key. No key material."""
import collections, os, time
import jwt, requests

key = open(os.environ["ASC_KEY_PATH"]).read()
now = int(time.time())
token = jwt.encode(
    {"iss": os.environ["ASC_ISSUER_ID"], "iat": now, "exp": now + 600, "aud": "appstoreconnect-v1"},
    key, algorithm="ES256", headers={"kid": os.environ["ASC_KEY_ID"], "typ": "JWT"})
response = requests.get(
    "https://api.appstoreconnect.apple.com/v1/certificates",
    headers={"Authorization": "Bearer " + token},
    params={"limit": 200}, timeout=60)
print("certificate list HTTP", response.status_code)
if not response.ok:
    print(response.text[:500])
    raise SystemExit(0)
counts = collections.Counter()
for item in response.json().get("data", []):
    attrs = item.get("attributes", {})
    kind = attrs.get("certificateType", "?")
    counts[kind] += 1
    print(f"  {kind}: {attrs.get('name', '')}")
print("counts:", dict(counts))
