# FFmpeg 9.1 for macOS (Apple silicon), limited build for Encwise

Encwise に同梱している、機能を絞った ffmpeg / ffprobe のソース一式とビルドの手順です。GPL v3。

- H.264・HEVC・AAC のエンコーダーとデコーダーは入っていません。AAC (aac_at) と、ハードウェアでの H.264・HEVC の書き出し (VideoToolbox) は、macOS の機能を呼びます
- ソースに変更は加えていません（libvorbis の configure から、今の Xcode にないオプションを1つ外しています）

## 作り方 / How to build

Xcode のコマンドラインツールが要ります。CMake・Meson・Ninja は `sources.txt` の場所から取って、`dl/` に `cmake.tar.gz`・`meson.tar.gz`・`ninja.zip` の名前で置きます。

```bash
bash build.sh .
```

`out/` に ffmpeg と ffprobe ができます。ファイルの SHA-256 は `SHA256SUMS.txt` にあります。

This archive contains the complete corresponding source of the binaries. Place CMake, Meson and Ninja (see `sources.txt`) in `dl/`, then run the command above.
