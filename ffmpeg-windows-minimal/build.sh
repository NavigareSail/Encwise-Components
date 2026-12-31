#!/bin/bash
# 機能を絞った Windows (x64) の ffmpeg を作る。BtbN さんのビルド手順 (MIT) を使う。
# 使い方: bash ffmpeg-windows-minimal/build.sh <作業フォルダ> <出力フォルダ>    （Linux と docker が要る）
#         最後に --prepare を付けると、手順を直すところまでで止まる（docker は要らない）
set -euo pipefail
WORK="$1"; OUT="$2"; MODE="${3:-}"

# ビルド手順と ffmpeg は、版を固定する
RECIPE=572b5a81cf03f3b5cee8763e21d8bac1201edf0b
FFMPEG=0cad0744d7b8346c4100412f72cf338f814862d9
BRANCH=release/9.1
# 作った日付。ビルドし直すときに直す
NAME=encwise-minimal-20261231

# --- 入れる部品。ここにないものは、取ってくることもしない
LIBRARIES="libiconv zlib fribidi libxml2 fonts libvorbis vmaf dav1d dvd libass libbluray libmp3lame libopus libvpx svtav1 zimg"

# --- 入れるコーデック。H.264・HEVC・AAC は、読むほうも書くほうも入れない
DECODERS="libdav1d,vp8,vp9,theora,ffv1,huffyuv,ffvhuff,utvideo,rawvideo,wrapped_avframe"
DECODERS+=",mpeg1video,mpeg2video,ac3,mp1,mp2,mp3float,pcm_*"
DECODERS+=",libopus,opus,vorbis,flac,alac,wavpack"
DECODERS+=",mjpeg,png,bmp,gif,webp,tiff"
DECODERS+=",ass,ssa,srt,subrip,webvtt,movtext,text,ccaption,dvdsub,dvbsub,pgssub,xsub"
ENCODERS="libsvtav1,libvpx_vp9,ffv1,rawvideo,wrapped_avframe"
ENCODERS+=",libopus,libmp3lame,libvorbis,flac,alac,pcm_s16le,pcm_s24le,pcm_s32le,pcm_f32le"
ENCODERS+=",mjpeg,png,bmp"
ENCODERS+=",ass,ssa,srt,subrip,webvtt,movtext,text,dvdsub"

CONFIGURE="--enable-gpl --enable-version3 --disable-debug --disable-autodetect --disable-network --disable-ffplay"
CONFIGURE+=" --disable-hwaccels --disable-indevs --enable-indev=lavfi --disable-outdevs"
CONFIGURE+=" --disable-decoders --enable-decoder=$DECODERS --disable-encoders --enable-encoder=$ENCODERS"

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

# --- 入れる部品と設定を、上の一覧にする
FINAL=scripts.d/zz-final.sh
for lib in $LIBRARIES; do
    grep -qx "    echo $lib" "$FINAL" || { echo "Unknown library: $lib"; exit 1; }
done
LIBRARIES="$LIBRARIES" perl -0pi -e '
    my $list = join "", map { "    echo $_\n" } split / /, $ENV{LIBRARIES};
    s/(ffbuild_depends\(\) \{\n).*?(\})/$1$list$2/s' "$FINAL"
cat > variants/win64-minimal.sh <<EOF
#!/bin/bash
source "\$(dirname "\$BASH_SOURCE")"/windows-install-static.sh
FF_CONFIGURE="$CONFIGURE"
FF_CFLAGS=""
FF_CXXFLAGS=""
FF_LDFLAGS=""
GIT_BRANCH="master"
LICENSE_FILE="COPYING.GPLv3"
EOF

# --- ffmpeg の版を固定し、作ったものが分かる名前を付ける
edit build.sh '    cd ffmpeg
' "    cd ffmpeg
    git checkout $FFMPEG
"
edit build.sh '--extra-version="\$(date +%Y%m%d)"' "--extra-version=$NAME"
# --- コンパイルの前に、有効になった機能を確かめる。入れないはずのものがあるか、要るものがなければ止める
edit build.sh '    make -j\$(nproc) V=1' '    if grep -E "define CONFIG_[A-Z0-9_]*(H264|HEVC|VVC|H263|MPEG4|VC1|WMV|PRORES|AAC|EAC3|DCA|TRUEHD|AMR|LIBX26)[A-Z0-9_]*_(DECODER|ENCODER) 1" config_components.h; then exit 1; fi
    if grep -E "define CONFIG_[A-Z0-9_]+_HWACCEL 1" config_components.h; then exit 1; fi
    for c in LIBDAV1D_DECODER VP9_DECODER MPEG2VIDEO_DECODER AC3_DECODER PCM_DVD_DECODER LIBOPUS_DECODER MP3FLOAT_DECODER DVDSUB_DECODER PGSSUB_DECODER \
             LIBSVTAV1_ENCODER LIBVPX_VP9_ENCODER LIBOPUS_ENCODER LIBMP3LAME_ENCODER LIBVORBIS_ENCODER FLAC_ENCODER PCM_S24LE_ENCODER WRAPPED_AVFRAME_ENCODER MJPEG_ENCODER \
             DVDVIDEO_DEMUXER BLURAY_PROTOCOL LAVFI_INDEV SUBTITLES_FILTER ZSCALE_FILTER LIBVMAF_FILTER HQDN3D_FILTER CROPDETECT_FILTER NLMEANS_FILTER BWDIF_FILTER MOVIE_FILTER \
             H264_PARSER HEVC_PARSER AAC_PARSER NUT_MUXER MP4_MUXER MATROSKA_MUXER WEBM_MUXER; do
        grep -q "define CONFIG_\${c} 1" config_components.h || { echo "Missing: \$c"; exit 1; }
    done
    make -j\$(nproc) V=1'
# 1回だけのビルドなので、途中の結果は書き出さない
sed -i '/cache-from = /d; /cache-to   = /d' makeimage.sh

export GITHUB_REPOSITORY=encwise/ffmpeg BUILDKIT_PROGRESS=plain

# --- 使わない部品の手順を消す。消す前と後で、ビルドの内容が同じことを確かめる
./generate.sh win64 minimal 9.1
cp Dockerfile "$WORK/Dockerfile.before"
for script in scripts.d/*.sh scripts.d/*/*.sh; do
    case "$script" in scripts.d/1?-*.sh | "$FINAL") continue ;; esac   # 1?- は土台
    grep -qF "SELF=\"$script\"" Dockerfile || rm "$script"
done
find scripts.d -mindepth 1 -type d -empty -delete
./generate.sh win64 minimal 9.1
cmp Dockerfile "$WORK/Dockerfile.before"
git add -A -N .
git diff HEAD > "$OUT/changes.patch"
if [[ "$MODE" == --prepare ]]; then exit 0; fi

./makeimage.sh win64 minimal 9.1
./build.sh win64 minimal 9.1

ZIP="$(ls artifacts/*.zip)"
TITLE="$(basename "$ZIP" | sed "s/-win64-minimal-9.1.zip$/-$NAME-win64/")"
mv "$ZIP" "$OUT/$TITLE.zip"

# --- 対応するソース一式：部品、ffmpeg、ビルド手順、変更
SRC="$WORK/$TITLE-sources"
mkdir -p "$SRC/libraries"
find .cache/downloads -type f -name '*.tar.xz' -exec cp {} "$SRC/libraries/" \;
git clone -q --filter=blob:none --branch "$BRANCH" https://github.com/FFmpeg/FFmpeg.git "$WORK/ffmpeg"
git -C "$WORK/ffmpeg" archive --format=tar --prefix=ffmpeg/ "$FFMPEG" | xz -T0 > "$SRC/ffmpeg-$FFMPEG.tar.xz"
git archive --format=tar --prefix=FFmpeg-Builds/ "$RECIPE" | xz > "$SRC/FFmpeg-Builds-$RECIPE.tar.xz"
cp "$OUT/changes.patch" "$SRC/"
(cd "$SRC" && find . -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS)
tar -C "$WORK" -cf "$OUT/$TITLE-sources.tar" "$TITLE-sources"

# --- libdvdcss などが残っていないかを確かめる
mkdir "$WORK/check"
unzip -q "$OUT/$TITLE.zip" -d "$WORK/check"
for name in ffmpeg.exe ffprobe.exe; do
    EXE="$(find "$WORK/check" -name "$name")"
    [[ -f "$EXE" ]]
    if strings -a "$EXE" | grep -i dvdcss; then echo "libdvdcss was found in $name"; exit 1; fi
done
if ls "$SRC/libraries" | grep -i -E 'dvdcss|x26[45]|openh264|kvazaar|fdk'; then echo "Unexpected sources"; exit 1; fi
(cd "$OUT" && sha256sum ./*.zip ./*.tar | tee SHA256SUMS && ls -l)
