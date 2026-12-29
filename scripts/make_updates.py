"""models.json と ffmpeg.json から、Encwise が読む一覧 updates.json を作る。新しいものほど上に並べる。

使い方: python3 scripts/make_updates.py
"""
import json, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
RELEASES = "https://github.com/NavigareSail/Encwise-Components/releases/download/"
mac = {}
for name in ("ffmpeg.json", "models.json"):
    for m in json.loads((ROOT / name).read_text(encoding="utf-8")):
        kind = m["kind"]
        e = {"id": m.get("build") or (m["files"][0]["sha256"] if kind == "alice" else m["tag"]), "version": m["version"], "title": m.get("name", m["title"]),
             "base": RELEASES + m["tag"] + "/", "source": m["source"],
             "files": [{k: f[k] for k in ("path", "size", "sha256")} for f in m["files"]]}
        if "min" in m:
            e["min"] = m["min"]
        mac.setdefault(kind, []).append(e)
(ROOT / "updates.json").write_text(json.dumps({"format": 1, "mac": mac}, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
