# AI人狼（仮）

端末の中だけで動くAIと遊ぶ、人狼ゲームのiPhone・iPadアプリです（開発中）。

- あなた1人と、AIの4人で対戦します。
- 旅館、修学旅行、夜行列車など11の舞台から1つが選ばれ、事件と人物の関係を説明してから始まります。
- 登場人物は、性別・年代・話し方・見た目の違う22人から、舞台の立場に合う人を選びます。名前も毎回変わります。
- 目撃証言、言い訳、現場の手がかりをもとに話し合います。人狼と狂人は嘘をつきます。
- 誰を疑うか、投票、占い、勝敗はコードが決め、AIはセリフだけを書きます。
- AIモデル（Gemma 4 E2B または E4B）は、初回の起動時に Hugging Face から取得します。会話は端末の外に送りません。

## 構成

| 場所 | 中身 |
|---|---|
| `Sources/WerewolfCore` | ゲームの進行、AIの作戦、セリフの指示と点検 |
| `Sources/WerewolfSim` | Mac でAIだけの試合を流す道具 |
| `App` | iPhone・iPad アプリ（XcodeGen） |
| `Tests` | 進行のテスト |

## ビルドについて

推論に使うパッケージ（`../AI_LLM/Packages` の CompanionCore と LocalLLMKit）は公開していないため、このリポジトリだけではビルドできません。

パッケージがある環境では、`App` で `xcodegen generate` を実行し、`Werewolf.xcodeproj` を開きます（iOS 26 以降、メモリ 8GB 以上）。実機に入れるには、`private/Signing.xcconfig` に `DEVELOPMENT_TEAM = チームID` を書きます。

## ライセンス

[PolyForm Noncommercial License 1.0.0](LICENSE.md) です。ソースは公開していますが、使えるのは**商用でない目的だけ**です（オープンソースのライセンスではありません）。

- **使ってよい**：個人の勉強・趣味・遊び、研究や実験、学校・公的な研究機関・非営利団体での利用。改変や再配布も、商用でなければできます。
- **使えない**：販売、広告や課金のあるアプリ・サービスへの組み込み、仕事での利用など。
- **必ずすること**：コードや絵の一部でも使って配るときは、`LICENSE.md`（またはそのURL）と、次の表示を付けてください。

```
Required Notice: Copyright (c) 2026 ninjya54 (https://github.com/ninjya54)
Required Notice: This work uses "AI人狼" (AI_WolfGame) - https://github.com/ninjya54/AI_WolfGame
```

ここでの説明は要約です。食い違うときは `LICENSE.md` の英文が優先します。AIモデル（Gemma 4）はこのリポジトリに含まれず、配布元の条件に従います。
