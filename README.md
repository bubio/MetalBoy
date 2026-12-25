# MetalBoy

macOS 10.13 以降で動作する GAME BOY(DMG) エミュレーター。Objective-C + Metal 製。

<p align="center">
  <a href="https://github.com/bubio/MetalBoy/releases/latest">
    <img src="https://img.shields.io/github/v/release/bubio/MetalBoy" alt="Latest Release">
  </a>
  <a href="https://github.com/bubio/MetalBoy/actions/workflows/ci.yml">
    <img src="https://github.com/bubio/MetalBoy/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI">
  </a>
  <a href="https://github.com/bubio/MetalBoy/blob/main/LICENSE">
    <img src="https://img.shields.io/github/license/bubio/MetalBoy" alt="License">
  </a>
  <a href="https://github.com/bubio/MetalBoy/releases/latest">
    <img src="https://img.shields.io/github/downloads/bubio/MetalBoy/total.svg" alt="Downloads">
  </a>
</p>

<p align="center">
  <img src="docs/screenshot.png" alt="MetalBoy で Tobu Tobu Girl のタイトル画面を表示したところ" width="592"><br>
  <sub>Screenshot: <a href="https://tangramgames.itch.io/tobutobugirl">Tobu Tobu Girl</a> by Tangram Games, licensed under <a href="https://creativecommons.org/licenses/by/4.0/">CC BY 4.0</a>.</sub>
</p>

## 概要

MetalBoy は初代 GAME BOY(DMG) のゲームを遊べる CLI 起動型のエミュレーターです。
ターミナルから ROM ファイルを指定して起動すると、ゲーム画面のウィンドウと音声だけで遊べます。
ゲーム画面以外の GUI(メニュー・設定画面など)や設定ファイルはなく、設定は起動時のオプションだけで行います。

- 対応カートリッジ: MBC0 / MBC1 / MBC2 / MBC3(+RTC 簡易) / MBC5
- CGB(GAME BOY Color) 専用 ROM は非対応(起動時にエラー終了)
- BIOS(ブート ROM) は不要です
- テスト ROM(blargg / Mooneye) でエミュレーション精度を検証しています

## 動作条件

| 項目 | 内容 |
|---|---|
| OS | Intel: macOS 10.13 以降 / Apple シリコン: macOS 11 以降 |
| GPU | Metal 対応 Mac(非対応の場合はエラー終了) |

## インストール

[Releases](https://github.com/bubio/MetalBoy/releases) から、お使いの Mac に合う ZIP をダウンロードして展開します。

| Mac | ファイル |
|---|---|
| Apple シリコン | `MetalBoy-<version>-macos-apple_silicon.zip` |
| Intel | `MetalBoy-<version>-macos-intel.zip` |

公証(notarization)を受けていないため、初回のみ隔離属性を外してください。

```sh
xattr -dr com.apple.quarantine MetalBoy.app
```

## 使い方

### 起動

ターミナルから ROM ファイルを指定して起動します。

```sh
/path/to/MetalBoy.app/Contents/MacOS/MetalBoy path/to/game.gb
```

オプション:

```
Usage: MetalBoy [--scale 1-8] [--volume 0-100] <rom-path>

  <rom-path>    GAME BOY ROM ファイルのパス(必須)
  --scale N     画面スケール。整数 1〜8(既定 3)
  --volume P    音量。整数 0〜100(既定 50)
  --help, -h    バージョンと使い方を表示して終了
```

`open` でも起動できます。この場合、ROM は絶対パスで指定してください。
ヘルプやエラーは、`open` を実行したターミナルに表示します。

```sh
open MetalBoy.app --args --scale 4 /path/to/game.gb
open MetalBoy.app --args --help
```

オプションを省略した場合は既定値(スケール x3・音量 50%)で起動します。
範囲外の値を指定した場合、既定値へフォールバックせず許容範囲を示すエラーで即座に失敗します。

### キー操作

| キー | ボタン |
|---|---|
| 矢印キー | 十字キー(↑↓←→) |
| Z | B |
| X | A |
| Enter | Start |
| スペース | Select |
| Cmd+Q / ウィンドウを閉じる | 終了 |

### コントローラー操作

macOS が対応するゲームコントローラーを接続すると、そのまま使えます(起動後の接続も可)。
割当は固定で、キーボードと同時に使えます。

| コントローラー | ボタン |
|---|---|
| 十字キー / 左スティック | 十字キー(↑↓←→) |
| 右ボタン / 上ボタン(Xbox: B / Y、PlayStation: ○ / △) | A |
| 下ボタン / 左ボタン(Xbox: A / X、PlayStation: × / □) | B |
| メニューボタン(PlayStation: OPTIONS) / R1・RB | Start |
| オプションボタン(PlayStation: SHARE・CREATE) / L1・LB | Select |

Xbox / PlayStation のコントローラーは macOS 10.15 以降が必要です。10.14 以前は MFi 対応のもののみで、
Start / Select には R1 / L1 を使います。

ゲーム進行以外のランタイム操作(ポーズ等)はありません。終了操作のみです。

### セーブデータ

電池バックアップ対応のカートリッジでは、ROM と同じ場所に
`<ROM ベース名>.sav`(SRAM の生ダンプ)が作成されます。

- 起動時に自動的に復元し、終了時に書き出します
- 既存の `.sav` のサイズ不一致や読み取り不能な場合は、黙って上書きせず
  **起動に失敗**します(セーブデータを壊しません)

## ソースからビルド

[Xcode](https://developer.apple.com/xcode/) 16 以降と [XcodeGen](https://github.com/yonaskolb/XcodeGen) が必要です
(`scripts/xcodegen.sh` を使えば XcodeGen のインストールは不要)。

Xcode 27 は macOS 12 未満を対象にできないため、Xcode 27 でのビルドは macOS 12 以降用になります。
macOS 10.13 から動くバイナリは Xcode 16 で作成します(配布物は CI が Xcode 16.0 で作成)。

### 手順

```sh
cd MetalBoy
xcodegen generate       # project.yml から MetalBoy.xcodeproj を生成
xcodebuild -project MetalBoy.xcodeproj -scheme MetalBoy -configuration Debug build
```

### テスト

回帰テストは `MetalBoy/Tests/` にあります。

```sh
xcodebuild -project MetalBoy.xcodeproj -scheme MetalBoy -destination 'platform=macOS' test
# 単一クラスなら -only-testing:MetalBoyTests/MBPPUTests のように絞り込めます
```

テスト ROM(リポジトリには同梱されません)を用いて精度を検査するための
ヘッドレスツールも付属しています(macOS 向けビルド手順):

- `metalboy-testrom`: blargg 系テスト ROM を `runFrames:` で駆動し、シリアル出力を stdout へ出力
- `metalboy-mooneye`: Mooneye 系テスト ROM の判定ツール(PASS / FAIL / TIMEOUT)

スイート一覧と合格基準は [`MetalBoy/Tests/TEST-ROMS.md`](MetalBoy/Tests/TEST-ROMS.md) を参照してください。

単体テストとテスト ROM(自動取得)による検査は、`./scripts/test.sh` でまとめて実行できます。

### 配布とリリース

```sh
./scripts/package.sh    # dist/ に Apple シリコン版と Intel 版の ZIP を作成
# ZIP ごとに検査する。Xcode 27 で作った場合は --min-macos 12.0 を付ける
./scripts/check_package.sh dist/MetalBoy-<version>-macos-apple_silicon.zip
./scripts/check_package.sh dist/MetalBoy-<version>-macos-intel.zip
```

リリース時は `MetalBoy/project.yml` の `MARKETING_VERSION` を更新し、同じ番号のタグ(`vX.Y.Z`)で
GitHub Release を公開します。CI が検証済みの ZIP と `SHA256SUMS` を添付します。

## アーキテクチャ

`UI → Features → Core` の一方向依存による 3 層構成です:

| レイヤー | 内容 |
|---|---|
| **MetalBoyCore** (static lib) | CPU / Memory / Cartridge / PPU / APU / Joypad。OS 依存を排除したポータブルな純粋コア |
| **MetalBoyFeatures** (static lib) | `MBEmulatorSession`、オプション解析、`.sav` 入出力、エラー変換。UI との境界はプロトコル(`Ports/MBPorts.h`) |
| **MetalBoy** (app) | AppKit + MetalKit + AudioToolbox + GameController によるポート実装 |

ドキュメント:

- [`docs/dev/architecture.md`](docs/dev/architecture.md) — アーキテクチャとポート契約の詳細
- [`docs/dev/core-fidelity-notes.md`](docs/dev/core-fidelity-notes.md) — 精度検証で判明した実装メモ

`docs/dev` は開発者向け資料の非公開サブモジュールです。ビルドや実行には不要で、アクセス権がある場合のみ `git submodule update --init docs/dev` で取得します。

## License

[MIT License](LICENSE)
