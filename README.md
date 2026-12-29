# Encwise-Models

動画エンコーダー「Encwise 2」が使う AI モデルの、予備の置き場所です。

Encwise はモデルを配布元からダウンロードします。配布元から取れないときだけ、ここの [Releases](https://github.com/NavigareSail/Encwise-Models/releases) から取ります。
ファイルの内容は配布元と同じで、変更していません。大きさと SHA-256 は [models.json](models.json) にあり、置くときと、Encwise がダウンロードしたときに確かめます。

Releases のファイル名の `__` は、もとの場所の `/` です。

These are unmodified copies of third-party models, kept as a fallback for Encwise 2. Each model remains under the license of its authors.

## モデル

### SCNet XL IHF（音楽の分離）— `scnet-xl-ihf-1`

- Copyright (c) 2024 Roman Solovyev (ZFTurbo)
- ライセンス：MIT（[ライセンス文](licenses/scnet-xl-ihf-1.txt)）
- 配布元：https://github.com/ZFTurbo/Music-Source-Separation-Training

### Speaker Diarization Community-1 (Embedding)（話し手の区別）— `voiceprint-1`

- 作者：pyannote、WeSpeaker、BUT Speech@FIT、Fluid Inference
- ライセンス：[Creative Commons Attribution 4.0 International](https://creativecommons.org/licenses/by/4.0/)（[ライセンス文](licenses/CC-BY-4.0.txt)、[作者の表示と範囲](licenses/voiceprint-1-NOTICE.md)、[配布元の説明と引用](licenses/voiceprint-1-README.md)）
- 元のモデル：https://huggingface.co/pyannote/speaker-diarization-community-1
- 配布元：https://huggingface.co/FluidInference/speaker-diarization-coreml
- Fluid Inference が、元のモデルを Core ML の形式に変えたもののうち、FBank と Embedding です。ここでは変更していません。

### Whisper tiny（言語の自動判定）— `language-1`

- Copyright (c) 2022 OpenAI、Core ML への変換は Copyright (c) 2024 argmax, inc.（WhisperKit）
- ライセンス：MIT（[ライセンス文](licenses/language-1.txt)）
- 配布元：https://huggingface.co/argmaxinc/whisperkit-coreml

### Alice-1（画質の予測）— `alice-1-b3bfff0`

- Copyright (c) 2026 Jakub Krąpiec
- ライセンス：MIT（[ライセンス文](licenses/alice-1.txt)）
- 配布元：https://huggingface.co/jakubkrapiec/alice-1
- Encwise には、同じ数値を小さい形式に変えたものが入っています。環境設定の「ファイルから…」で、この model.txt も選べます。

## 権利をお持ちの方へ

掲載に問題があれば、Issues でお知らせください。
