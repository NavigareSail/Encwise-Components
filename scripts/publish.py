"""models.json に書いたモデルを配布元から取り、大きさと SHA-256 を確かめて Releases に置く。

使い方: python3 scripts/publish.py            （GitHub Actions の中で動かす。gh を使う）
        python3 scripts/publish.py --check    （取って確かめるだけ。何も公開しない）
置いてあるリリースは作り直さない。モデルを変えるときは、新しいタグで足す。
Releases のファイル名には / を使えないので、__ に置き換える。
"""
import hashlib, json, pathlib, subprocess, sys, tempfile, urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
CHECK = "--check" in sys.argv


def fetch(url, to, size, sha256):
    h, n = hashlib.sha256(), 0
    with urllib.request.urlopen(url, timeout=60) as r, open(to, "wb") as f:
        while chunk := r.read(1 << 20):
            h.update(chunk)
            n += len(chunk)
            f.write(chunk)
    if n != size or h.hexdigest() != sha256:
        sys.exit(f"Does not match models.json: {url}")


def published(tag):
    r = subprocess.run(["gh", "release", "view", tag, "--json", "isDraft", "--jq", ".isDraft"], capture_output=True, text=True)
    return r.returncode == 0 and r.stdout.strip() == "false"


def notes(m):
    return (f"{m['title']}\n\n- ライセンス: {m['license']}\n- 配布元: <{m['page']}>\n- 内容は配布元と同じです。変更していません。\n"
            "- ファイル名の `__` は、もとの場所の `/` です。\n- 作者とくわしい条件は、README と、添付のライセンス文にあります。")


for m in json.loads((ROOT / "models.json").read_text(encoding="utf-8")):
    tag = m["tag"]
    if not CHECK and published(tag):
        # ファイルはそのままで、説明だけを今の書き方にそろえる
        subprocess.run(["gh", "release", "edit", tag, "--notes", notes(m)], check=True)
        print("already published:", tag)
        continue
    with tempfile.TemporaryDirectory() as d:
        assets = []
        for f in m["files"]:
            to = pathlib.Path(d) / f["path"].replace("/", "__")
            fetch(m["source"] + f["path"], to, f["size"], f["sha256"])
            assets.append(str(to))
        print("verified:", tag, len(assets), "files")
        if CHECK:
            continue
        # 途中で失敗した下書きが残っていたら、作り直す
        subprocess.run(["gh", "release", "delete", tag, "--yes"], capture_output=True)
        texts = [str(ROOT / "licenses" / t) for t in m["licenses"]]
        subprocess.run(["gh", "release", "create", tag, "--title", f"{m['title']} ({tag})", "--notes", notes(m), *assets, *texts], check=True)
        print("published:", tag)
