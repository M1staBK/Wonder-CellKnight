# Usage: MESHY_API_KEY=msy_... python tools/make_models.py
import json, os, time, urllib.request

KEY = os.environ["MESHY_API_KEY"]
URL = "https://api.meshy.ai/openapi/v2/text-to-3d"
STYLE = ", original stylized game character, smooth clean shapes, vivid colors, full body"
MODELS = {
    "hero": "small brave knight with a round helmet and red cape" + STYLE,
    "walker": "grumpy round mushroom beast" + STYLE,
    "flyer": "chubby cave bat creature with spread wings" + STYLE,
    "boss": "huge horned stone golem guardian" + STYLE,
}

def call(url, data=None):
    req = urllib.request.Request(url, json.dumps(data).encode() if data else None,
        {"Authorization": "Bearer " + KEY, "Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)

def task(data):
    tid = call(URL, data)["result"]
    while True:
        t = call(URL + "/" + tid)
        print("  ", t["status"], t.get("progress", 0))
        if t["status"] == "SUCCEEDED":
            return tid, t
        if t["status"] in ("FAILED", "CANCELED", "EXPIRED"):
            raise SystemExit(t.get("task_error"))
        time.sleep(10)

os.makedirs("assets/models", exist_ok=True)
for name, prompt in MODELS.items():
    path = "assets/models/%s.glb" % name
    if os.path.exists(path):
        continue  # never pay twice
    print(name)
    pid, _ = task({"mode": "preview", "prompt": prompt, "ai_model": "latest",
                   "should_remesh": True, "target_polycount": 8000})
    _, done = task({"mode": "refine", "preview_task_id": pid, "enable_pbr": True})
    urllib.request.urlretrieve(done["model_urls"]["glb"], path)
    print("saved", path)
