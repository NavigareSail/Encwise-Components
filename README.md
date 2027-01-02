# Encwise-Components

動画エンコーダー「Encwise」が使う AI モデルと ffmpeg の置き場所です。Encwise で動作を確認したものだけを置いています。

Encwise は、ここの [Releases](https://github.com/NavigareSail/Encwise-Components/releases) からダウンロードします。取れないときは、配布元から取ります。
ファイルの内容は配布元と同じで、変更していません（Windows 用の ffmpeg と、機能を絞った Mac 用の ffmpeg は、Encwise で作ったものです）。モデルの大きさと SHA-256 は [models.json](models.json) にあり、置くときと、Encwise がダウンロードしたときに確かめます。

Releases のファイル名の `__` は、もとの場所の `/` です。

These are unmodified copies of third-party models, and ffmpeg builds, kept for the video encoder Encwise. The Windows builds and the minimal macOS build of ffmpeg are made for Encwise, without libdvdcss. Each model remains under the license of its authors.

## モデル

### SCNet XL IHF（音楽の分離）— `scnet-xl-ihf-1`

- Copyright (c) 2024 Roman Solovyev (ZFTurbo)
- ライセンス：MIT（[ライセンス文](licenses/scnet-xl-ihf-1.txt)）
- 配布元：<https://github.com/ZFTurbo/Music-Source-Separation-Training>

### Speaker Diarization Community-1 (Embedding)（話し手の区別）— `voiceprint-1`

- 作者：pyannote、WeSpeaker、BUT Speech@FIT、Fluid Inference
- ライセンス：[Creative Commons Attribution 4.0 International](https://creativecommons.org/licenses/by/4.0/)（[ライセンス文](licenses/CC-BY-4.0.txt)、[作者の表示と範囲](licenses/voiceprint-1-NOTICE.md)、[配布元の説明と引用](licenses/voiceprint-1-README.md)）
- 元のモデル：<https://huggingface.co/pyannote/speaker-diarization-community-1>
- 配布元：<https://huggingface.co/FluidInference/speaker-diarization-coreml>
- Fluid Inference が、元のモデルを Core ML の形式に変えたもののうち、FBank と Embedding です。ここでは変更していません。

### Whisper tiny（言語の自動判定）— `language-1`

- Copyright (c) 2022 OpenAI、Core ML への変換は Copyright (c) 2024 argmax, inc.（WhisperKit）
- ライセンス：MIT（[ライセンス文](licenses/language-1.txt)）
- 配布元：<https://huggingface.co/argmaxinc/whisperkit-coreml>

### Whisper large-v3-turbo（音声認識）— `speech-1`

- Copyright (c) 2022 OpenAI、Core ML への変換は Copyright (c) 2024 argmax, inc.（WhisperKit）
- ライセンス：MIT（[ライセンス文](licenses/speech-1.txt)）
- 配布元：<https://huggingface.co/argmaxinc/whisperkit-coreml>（`openai_whisper-large-v3-v20240930_547MB`）

### Alice-1（画質の予測）— `alice-1-b3bfff0`

- Copyright (c) 2026 Jakub Krąpiec
- ライセンス：MIT（[ライセンス文](licenses/alice-1.txt)）
- 配布元：<https://huggingface.co/jakubkrapiec/alice-1>
- Encwise には、同じ数値を小さい形式に変えたものが入っています。環境設定の「ファイルから…」で、この model.txt も選べます。

## ffmpeg

### FFmpeg 9.1（Mac、Apple シリコン）— `ffmpeg-9.1-macos-arm64`

- 開発者：FFmpeg developers（<https://ffmpeg.org/>）
- ビルド：Martin Riedl（<https://ffmpeg.martin-riedl.de/>）。配布されているものと同じ内容で、変更していません。
- ライセンス：GNU General Public License v3（[ライセンス文](licenses/GPL-3.0.txt)）
- 対応するソース：同じリリースの `ffmpeg-9.1-macos-arm64-sources.tar` に、FFmpeg、組み込まれているライブラリ、ビルド手順をまとめてあります。

### FFmpeg 9.1（Mac、Apple シリコン、機能を絞ったもの）— `ffmpeg-9.1-macos-arm64-minimal-20270102`

- 開発者：FFmpeg developers（<https://ffmpeg.org/>）
- ビルド：Encwise。[ここの手順](ffmpeg-macos-minimal/build.sh)で作りました。H.264、HEVC、AAC のエンコーダーとデコーダー、libdvdcss は入っていません。AAC と、ハードウェアでの H.264・HEVC の書き出しには、macOS の機能を使います。
- ライセンス：GNU General Public License v3（[ライセンス文](licenses/GPL-3.0.txt)）
- 対応するソース：同じリリースの `ffmpeg-9.1-macos-arm64-minimal-source-20270102.tar.gz` に、FFmpeg、組み込まれているライブラリ、ビルド手順をまとめてあります。

### FFmpeg 9.1（Windows x64）— `ffmpeg-9.1-windows-x64-20261231`

- 開発者：FFmpeg developers（<https://ffmpeg.org/>）
- ビルド：Encwise。BtbN さんの手順（<https://github.com/BtbN/FFmpeg-Builds>、MIT）を使い、[ここの手順](ffmpeg-windows/build.sh)で作りました。libdvdcss を外してあるので、コピーガードのある DVD は読めません。
- ライセンス：GNU General Public License v3（[ライセンス文](licenses/GPL-3.0.txt)）
- 対応するソース：同じリリースの `…-sources.tar.001` と `.002` に、FFmpeg、組み込まれているライブラリ、ビルド手順をまとめてあります。1つにつなげてから展開します。

### FFmpeg 9.1（Windows x64、機能を絞ったもの）— `ffmpeg-9.1-windows-x64-minimal-20261231`

- 開発者：FFmpeg developers（<https://ffmpeg.org/>）
- ビルド：Encwise。BtbN さんの手順（<https://github.com/BtbN/FFmpeg-Builds>、MIT）を使い、[ここの手順](ffmpeg-windows-minimal/build.sh)で作りました。H.264、HEVC、AAC のエンコーダーとデコーダー、libdvdcss は入っていません。
- ライセンス：GNU General Public License v3（[ライセンス文](licenses/GPL-3.0.txt)）
- 対応するソース：同じリリースの `…-sources.tar` に、FFmpeg、組み込まれているライブラリ、ビルド手順をまとめてあります。

## 権利をお持ちの方へ

掲載に問題があれば、Issues でお知らせください。
