"""ffmpeg.json に書いた ffmpeg を、対応するソース一式と一緒に Releases に置く（GPL v3）。GitHub Actions の中で動かす。

ffmpeg と ffprobe は SHA-256 を確かめる。ソースは配布元から取り、置いたものの SHA-256 を SHA256SUMS に書く。
rav1e は Rust のライブラリも要るので、cargo vendor でまとめて入れる。置いてあるリリースは作り直さない。
"""
import hashlib, json, pathlib, shutil, subprocess, sys, tarfile, tempfile, time, urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent


def sha256(p):
    h = hashlib.sha256()
    with open(p, "rb") as f:
        while b := f.read(1 << 20):
            h.update(b)
    return h.hexdigest()


def fetch(urls, to):
    for wait in (0, 10, 30):
        time.sleep(wait)
        for u in urls:
            try:
                r = urllib.request.Request(u, headers={"User-Agent": "curl/8"})
                with urllib.request.urlopen(r, timeout=90) as i, open(to, "wb") as o:
                    shutil.copyfileobj(i, o)
                return
            except Exception as e:
                print("retry:", u, e)
    sys.exit(f"Could not download: {to.name}")


def notes(m):
    return (f"{m['title']}\n\n- ライセンス: GPL v3\n- 開発者: FFmpeg developers\n- ビルド: Martin Riedl (<{m['page']}>)\n"
            "- ffmpeg.zip と ffprobe.zip は、配布されているものと同じ内容です。変更していません。\n"
            f"- 対応するソース: {m['tag']}-sources.tar (FFmpeg、組み込まれているライブラリ、ビルド手順)")


for m in json.loads((ROOT / "ffmpeg.json").read_text(encoding="utf-8")):
    tag = m["tag"]
    r = subprocess.run(["gh", "release", "view", tag, "--json", "isDraft", "--jq", ".isDraft"], capture_output=True, text=True)
    if r.returncode == 0 and r.stdout.strip() == "false":
        subprocess.run(["gh", "release", "edit", tag, "--notes", notes(m)], check=True)
        print("already published:", tag)
        continue
    with tempfile.TemporaryDirectory() as d:
        d = pathlib.Path(d)
        out, src = d / "out", d / f"{tag}-sources"
        out.mkdir()
        src.mkdir()
        for f in m["files"]:
            fetch([m["source"] + f["path"]], out / f["path"])
            if sha256(out / f["path"]) != f["sha256"]:
                sys.exit("SHA-256 does not match: " + f["path"])
        for s in m["sources"]:
            p = src / s["file"]
            fetch(s["urls"], p)
            with tarfile.open(p) as t:
                if not t.next():
                    sys.exit("Empty archive: " + p.name)
            print("source:", p.name)
            if p.name.startswith("rav1e-"):
                with tarfile.open(p) as t:
                    t.extractall(d / "rav1e", filter="data")
                tree = next((d / "rav1e").iterdir())
                vendor = src / (p.name.split(".tar")[0] + "-crates")
                subprocess.run(["cargo", "vendor", "--locked", str(vendor)], cwd=tree, check=True, stdout=subprocess.DEVNULL)
        (src / "SHA256SUMS").write_text("".join(f"{sha256(p)}  {p.name}\n" for p in sorted(src.iterdir()) if p.is_file()))
        pack = out / f"{tag}-sources.tar"
        with tarfile.open(pack, "w") as t:
            t.add(src, src.name)
        shutil.copy(ROOT / "licenses" / "GPL-3.0.txt", out)
        (out / "SHA256SUMS").write_text("".join(f"{sha256(p)}  {p.name}\n" for p in sorted(out.iterdir())))
        subprocess.run(["gh", "release", "delete", tag, "--yes"], capture_output=True)
        subprocess.run(["gh", "release", "create", tag, "--title", m["title"], "--notes", notes(m), *map(str, sorted(out.iterdir()))], check=True)
        print("published:", tag)
