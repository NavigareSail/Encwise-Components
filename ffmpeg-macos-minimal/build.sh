#!/bin/bash
# 機能を絞った Mac (Apple シリコン) の ffmpeg を作る。H.264・HEVC・AAC の部品は入れず、macOS の部品を呼ぶところだけを入れる。
# 使い方: bash build.sh <作業フォルダ>   （dl/ にソース、zimg/ に zimg を置いておく）
set -euo pipefail
W="$(cd "$1" && pwd -P)"; J="${JOBS:-6}"
export MACOSX_DEPLOYMENT_TARGET=14.0 LC_ALL=C SDKROOT="$(xcrun --sdk macosx --show-sdk-path)"
unset CFLAGS CPPFLAGS CXXFLAGS LDFLAGS PKG_CONFIG_PATH
S="$W/src"; P="$W/deps"; T="$W/tools"
# 途中で止まったときは、FROM=部品の名前 で、そこから続けられる
[ -n "${FROM:-}" ] || rm -rf "$S" "$P"
rm -rf "$W/out"; mkdir -p "$S" "$P/lib/pkgconfig" "$T" "$W/out"
NAME=encwise-minimal-20270102

# --- ビルドに使う道具（一時的に使うだけ）
if [ ! -x "$T/cmake/CMake.app/Contents/bin/cmake" ]; then
  mkdir -p "$T/cmake" "$T/bin"
  tar xf "$W/dl/cmake.tar.gz" -C "$T/cmake" --strip-components 1
  tar xf "$W/dl/meson.tar.gz" -C "$T"; unzip -qo "$W/dl/ninja.zip" -d "$T/bin"
  printf '#!/bin/sh\nexec /usr/bin/python3 "%s/meson-1.9.1/meson.py" "$@"\n' "$T" > "$T/bin/meson"; chmod +x "$T/bin/"*
fi
# 場所の情報を残さない
cat > "$T/bin/mcc" <<EOF
#!/bin/sh
exec "$(xcrun -f clang)" -arch arm64 -mmacosx-version-min=14.0 "-ffile-prefix-map=$W=." "\$@"
EOF
sed 's#/clang"#/clang++"#' "$T/bin/mcc" > "$T/bin/mcxx"; chmod +x "$T/bin/mcc" "$T/bin/mcxx"
export PATH="$T/bin:$T/cmake/CMake.app/Contents/bin:/usr/bin:/bin:/usr/sbin:/sbin" CC=mcc CXX=mcxx OBJC=mcc
export PKG_CONFIG_LIBDIR="$P/lib/pkgconfig" PKG_CONFIG_SYSTEM_INCLUDE_PATH=/usr/include PKG_CONFIG_SYSTEM_LIBRARY_PATH=/usr/lib

un() { tar xf "$W/dl/$1" -C "$S"; }
step() { echo "=== $1 $(date +%T)"; }
auto() { local d=$1; shift; (cd "$S/$d"; ./configure --prefix="$P" --disable-shared --enable-static "$@"; make -j"$J"; make install); }
mes() { local d=$1; shift; (cd "$S/$d"; meson setup b --prefix="$P" --libdir=lib --buildtype=release --default-library=static --wrap-mode=nofallback "$@"; ninja -C b -j"$J" install); }
cmk() { local d=$1; shift; (cd "$S/$d"; cmake -S . -B bld -G Ninja -DCMAKE_INSTALL_PREFIX="$P" -DCMAKE_INSTALL_LIBDIR=lib -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF -DCMAKE_OSX_DEPLOYMENT_TARGET=14.0 -DCMAKE_OSX_ARCHITECTURES=arm64 "$@"; ninja -C bld -j"$J" install); }

step pkgconf; tar xf "$W/dl/pkgconf-2.3.0.tar.xz" -C "$S"; auto pkgconf-2.3.0; ln -sf "$P/bin/pkgconf" "$T/bin/pkg-config"
step ogg; un libogg-1.3.6.tar.gz; auto libogg-1.3.6
step vorbis; un libvorbis-1.3.7.tar.gz; sed -i '' 's/ -force_cpusubtype_ALL//g' "$S/libvorbis-1.3.7/configure"; auto libvorbis-1.3.7 --disable-examples --disable-docs
step opus; un opus-1.6.1.tar.gz; auto opus-1.6.1 --disable-doc --disable-extra-programs
step lame; un lame-3.100.tar.gz; cp "$S/opus-1.6.1/config.guess" "$S/opus-1.6.1/config.sub" "$S/lame-3.100/"; auto lame-3.100 --disable-frontend --disable-decoder
step vpx; un libvpx-1.17.0.tar.gz; (cd "$S/libvpx-1.17.0"; ./configure --prefix="$P" --target=arm64-darwin23-gcc --disable-examples --disable-tools --disable-docs --disable-unit-tests --enable-vp9-highbitdepth --enable-static --disable-shared
  # 設定の控え（作業フォルダの場所が入る）は、ライブラリに入れない
  make vpx_config.c; grep -q "$P" vpx_config.c; sed -i '' "s#--prefix=$P#--prefix=/usr/local#" vpx_config.c
  make -j"$J"; make install)
step svt; un SVT-AV1-4.2.0.tar.gz; cmk SVT-AV1-4.2.0 -DBUILD_APPS=OFF -DBUILD_TESTING=OFF
step dav1d; un dav1d-1.6.0.tar.xz; mes dav1d-1.6.0 -Denable_tools=false -Denable_tests=false
step vmaf; un vmaf-3.2.1.tar.gz; mes vmaf-3.2.1/libvmaf -Denable_tests=false -Denable_docs=false -Dbuilt_in_models=true
step freetype; un freetype-2.15.0.tar.xz; mes freetype-2.15.0 -Dharfbuzz=disabled -Dbrotli=disabled -Dpng=disabled -Dbzip2=disabled -Dzlib=disabled
step harfbuzz; un harfbuzz-15.2.0.tar.xz; mes harfbuzz-15.2.0 -Dauto_features=disabled -Dfreetype=enabled -Dcoretext=enabled -Dtests=disabled -Ddocs=disabled
step fribidi; un fribidi-1.0.18.tar.xz; mes fribidi-1.0.18 -Ddocs=false -Dtests=false -Dbin=false
step ass; un libass-0.17.5.tar.xz; auto libass-0.17.5 --disable-fontconfig --enable-coretext
step udfread; un libudfread-1.2.0.tar.xz; mes libudfread-1.2.0
# libxml2 は macOS に付いているものを使う
V=$(sed -n 's/.*LIBXML_DOTTED_VERSION "\(.*\)".*/\1/p' "$SDKROOT/usr/include/libxml2/libxml/xmlversion.h")
printf 'Name: libXML\nDescription: macOS\nVersion: %s\nLibs: -lxml2\nCflags: -I%s/usr/include/libxml2\n' "$V" "$SDKROOT" > "$P/lib/pkgconfig/libxml-2.0.pc"
step bluray; un libbluray-1.5.0.tar.xz; mes libbluray-1.5.0 -Dauto_features=disabled -Dfreetype=disabled -Dfontconfig=disabled -Dlibxml2=enabled -Dbdj_jar=disabled -Denable_tools=false
step zimg; cp -R "$W/zimg" "$S/zimg"; (cd "$S/zimg"; mkdir o; find src/zimg -name '*.cpp' ! -path '*/x86/*' | while read -r f; do echo "$f"; done | xargs -P "$J" -I{} sh -c 'mcxx -std=c++17 -O2 -DNDEBUG -DZIMG_ARM -Isrc/zimg -c "{}" -o "o/$(echo "{}" | tr / _).o"'
  ar rcs "$P/lib/libzimg.a" o/*.o; cp src/zimg/api/zimg.h src/zimg/api/zimg++.hpp "$P/include/"
  sed -e "s#@prefix@#$P#" -e 's#@exec_prefix@#${prefix}#' -e 's#@libdir@#${exec_prefix}/lib#' -e 's#@includedir@#${prefix}/include#' -e 's#@VERSION@#3.0.6#' -e 's#@STL_LIBS@#-lc++#' zimg.pc.in > "$P/lib/pkgconfig/zimg.pc")

step ffmpeg; un ffmpeg-9.1.tar.xz
# 入れるコーデック。H.264・HEVC・AAC は、ffmpeg とライブラリのものを入れない（Windows と同じ一覧）。aac_at・*_videotoolbox は macOS の部品を呼ぶだけ
D="libdav1d,vp8,vp9,theora,ffv1,huffyuv,ffvhuff,utvideo,rawvideo,wrapped_avframe,mpeg1video,mpeg2video,ac3,mp1,mp2,mp3float,pcm_*,libopus,opus,vorbis,flac,alac,wavpack,mjpeg,png,bmp,gif,webp,tiff,ass,ssa,srt,subrip,webvtt,movtext,text,ccaption,dvdsub,dvbsub,pgssub,xsub,aac_at,eac3_at"
E="libsvtav1,libvpx_vp9,ffv1,rawvideo,wrapped_avframe,libopus,libmp3lame,libvorbis,flac,alac,pcm_s16le,pcm_s24le,pcm_s32le,pcm_f32le,mjpeg,png,bmp,ass,ssa,srt,subrip,webvtt,movtext,text,dvdsub,aac_at,h264_videotoolbox,hevc_videotoolbox"
cd "$S/ffmpeg-9.1"
# lame には pkg-config がない。--extra-cflags に書くと、作業フォルダの場所が ffmpeg -version に残る
export CPATH="$P/include" LIBRARY_PATH="$P/lib"
./configure --arch=arm64 --target-os=darwin --cc=mcc --cxx=mcxx --pkg-config=pkg-config --pkg-config-flags=--static --extra-libs=-lc++ \
  --extra-version="$NAME" --enable-gpl --enable-version3 --disable-debug --disable-doc --disable-autodetect --disable-network --disable-ffplay \
  --disable-hwaccels --disable-indevs --enable-indev=lavfi --disable-outdevs \
  --enable-videotoolbox --enable-audiotoolbox --enable-zlib --enable-bzlib --enable-iconv --enable-libxml2 \
  --enable-libdav1d --enable-libsvtav1 --enable-libvpx --enable-libvmaf --enable-libzimg --enable-libass --enable-libfreetype --enable-libharfbuzz --enable-libfribidi \
  --enable-libbluray --enable-libmp3lame --enable-libopus --enable-libvorbis \
  --disable-decoders --enable-decoder="$D" --disable-encoders --enable-encoder="$E" || { tail -30 ffbuild/config.log; exit 1; }
if grep -E 'define CONFIG_[A-Z0-9_]*(H264|HEVC|VVC|H263|MPEG4|VC1|WMV|PRORES|AAC|EAC3|DCA|TRUEHD|AMR|LIBX26|OPENH264)[A-Z0-9_]*_(DECODER|ENCODER) 1' config_components.h | grep -vE '(AAC_AT|EAC3_AT)_(DECODER|ENCODER)|(H264|HEVC)_VIDEOTOOLBOX_ENCODER'; then echo "入れないはずの部品があります"; exit 1; fi
if grep -E 'define CONFIG_[A-Z0-9_]+_HWACCEL 1' config_components.h; then exit 1; fi
for c in LIBDAV1D_DECODER VP9_DECODER MPEG2VIDEO_DECODER AC3_DECODER AAC_AT_DECODER EAC3_AT_DECODER LIBOPUS_DECODER MP3FLOAT_DECODER DVDSUB_DECODER PGSSUB_DECODER \
  LIBSVTAV1_ENCODER LIBVPX_VP9_ENCODER LIBOPUS_ENCODER LIBMP3LAME_ENCODER LIBVORBIS_ENCODER FLAC_ENCODER PCM_S24LE_ENCODER PNG_ENCODER AAC_AT_ENCODER H264_VIDEOTOOLBOX_ENCODER HEVC_VIDEOTOOLBOX_ENCODER \
  BLURAY_PROTOCOL LAVFI_INDEV SUBTITLES_FILTER ZSCALE_FILTER LIBVMAF_FILTER HQDN3D_FILTER CROPDETECT_FILTER NLMEANS_FILTER BWDIF_FILTER MOVIE_FILTER H264_PARSER HEVC_PARSER AAC_PARSER \
  NUT_MUXER NUT_DEMUXER MP4_MUXER MATROSKA_MUXER WEBM_MUXER; do grep -q "define CONFIG_${c} 1" config_components.h || { echo "足りません: $c"; exit 1; }; done
make -j"$J"
cp ffmpeg ffprobe "$W/out/"; cp COPYING.GPLv3 "$W/out/LICENSE-ffmpeg.txt"; strip -S "$W/out/ffmpeg" "$W/out/ffprobe"
if strings -a "$W/out/ffmpeg" "$W/out/ffprobe" | grep -F -e "$W" -e /Users/ -e /Volumes/; then echo "作業フォルダの場所が残っています"; exit 1; fi
step done
