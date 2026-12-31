#!/bin/bash
# Windows (x64) の ffmpeg を作る。BtbN さんのビルド手順 (MIT) を使い、libdvdcss を外す。
# 使い方: bash ffmpeg-windows/build.sh <作業フォルダ> <出力フォルダ>    （Linux と docker が要る）
set -euo pipefail
WORK="$1"; OUT="$2"

# ビルド手順と ffmpeg は、版を固定する
RECIPE=572b5a81cf03f3b5cee8763e21d8bac1201edf0b
FFMPEG=0cad0744d7b8346c4100412f72cf338f814862d9
BRANCH=release/9.1
# 作った日付。ビルドし直すときに直す
NAME=encwise-20261231

mkdir -p "$WORK" "$OUT"
WORK="$(cd "$WORK" && pwd)"; OUT="$(cd "$OUT" && pwd)"
git clone -q https://github.com/BtbN/FFmpeg-Builds.git "$WORK/recipe"
cd "$WORK/recipe"
git checkout -q "$RECIPE"

# 1か所だけを直す。見つからなければ止める
edit() {
    grep -qF -- "$2" "$1" || { echo "Not found in $1: $2"; exit 1; }
    F="$2" T="$3" perl -0pi -e 's/\Q$ENV{F}\E/$ENV{T}/' "$1"
}

# --- libdvdcss を外す。libdvdread が実行時に読み込む部分も止める
rm scripts.d/50-dvd/30-libdvdcss.sh
DVDREAD=scripts.d/50-dvd/40-libdvdread.sh
edit "$DVDREAD" '-Dlibdvdcss=enabled' '-Dlibdvdcss=disabled'
edit "$DVDREAD" 'ffbuild_dockerbuild() {' 'ffbuild_dockerbuild() {
    # Disable runtime loading of libdvdcss in this distribution.
    perl -0pi -e '"'"'$n = s{#else\n(  /\* dlopening libdvdcss \*/)}{#elif 0\n$1}; END { exit($n == 1 ? 0 : 1) }'"'"' src/dvd_input.c'

# --- rav1e がビルド中に取る Rust の部品のソースを残す
edit scripts.d/50-rav1e.sh '    cargo update cc' '    cargo update cc
    mkdir -p "$FFBUILD_DESTPREFIX/share/sources"
    cargo vendor --versioned-dirs /tmp/rav1e-crates > /dev/null
    cp Cargo.lock /tmp/rav1e-crates/
    tar -C /tmp -I "xz -T0" -cf "$FFBUILD_DESTPREFIX/share/sources/rav1e-crates.tar.xz" rav1e-crates
    rm -rf /tmp/rav1e-crates'

# --- ffmpeg の版を固定し、作ったものが分かる名前を付ける
edit build.sh '    cd ffmpeg
' "    cd ffmpeg
    git checkout $FFMPEG
"
edit build.sh '--extra-version="\$(date +%Y%m%d)"' "--extra-version=$NAME"
# 1回だけのビルドなので、途中の結果は書き出さない
sed -i '/cache-from = /d; /cache-to   = /d' makeimage.sh
git diff HEAD > "$OUT/changes.patch"

export GITHUB_REPOSITORY=encwise/ffmpeg BUILDKIT_PROGRESS=plain
./makeimage.sh win64 gpl 9.1
./build.sh win64 gpl 9.1

ZIP="$(ls artifacts/*.zip)"
TITLE="$(basename "$ZIP" | sed "s/-win64-gpl-9.1.zip$/-$NAME-win64/")"
mv "$ZIP" "$OUT/$TITLE.zip"

# --- 対応するソース一式：部品、Rust の部品、ffmpeg、ビルド手順、変更
SRC="$WORK/$TITLE-sources"
mkdir -p "$SRC/libraries"
find .cache/downloads -type f -name '*.tar.xz' -exec cp {} "$SRC/libraries/" \;
docker run --rm ghcr.io/encwise/ffmpeg/win64-gpl-9.1:latest cat /opt/ffbuild/share/sources/rav1e-crates.tar.xz > "$SRC/libraries/rav1e-crates.tar.xz"
git clone -q --filter=blob:none --branch "$BRANCH" https://github.com/FFmpeg/FFmpeg.git "$WORK/ffmpeg"
git -C "$WORK/ffmpeg" archive --format=tar --prefix=ffmpeg/ "$FFMPEG" | xz -T0 > "$SRC/ffmpeg-$FFMPEG.tar.xz"
git archive --format=tar --prefix=FFmpeg-Builds/ "$RECIPE" | xz > "$SRC/FFmpeg-Builds-$RECIPE.tar.xz"
cp "$OUT/changes.patch" "$SRC/"
(cd "$SRC" && find . -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS)
tar -C "$WORK" -cf "$OUT/$TITLE-sources.tar" "$TITLE-sources"

# --- libdvdcss が残っていないかを確かめる
mkdir "$WORK/check"
unzip -q "$OUT/$TITLE.zip" -d "$WORK/check"
for name in ffmpeg.exe ffprobe.exe; do
    EXE="$(find "$WORK/check" -name "$name")"
    [[ -f "$EXE" ]]
    if strings -a "$EXE" | grep -i dvdcss; then echo "libdvdcss was found in $name"; exit 1; fi
done
if ls "$SRC/libraries" | grep -i dvdcss; then echo "libdvdcss was found in the sources"; exit 1; fi
(cd "$OUT" && sha256sum ./*.zip ./*.tar | tee SHA256SUMS && ls -l)
