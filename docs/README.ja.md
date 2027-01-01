<div align="center">

# RAID Panel

**Adaptec コントローラーが報告する内容を確認。ディスクを危険にさらさず RAID を練習。**

読み取り専用の Windows パネル、16 台ディスクのシミュレーター、オフラインのコマンドラインツール。

[English](../README.md) · [Русский](README.ru.md) · [Español](README.es.md) · [Português](README.pt.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [中文](README.zh.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [Українська](README.uk.md)

[![License MIT](https://img.shields.io/badge/License-MIT-22A669)](../LICENSE)
![Rust](https://img.shields.io/badge/Rust-000000?logo=rust&logoColor=white) ![C#](https://img.shields.io/badge/C%23-512BD4?logo=dotnet&logoColor=white) ![WinForms](https://img.shields.io/badge/WinForms-0078D4)

</div>

| シミュレーター：1 台故障のミラー | パネル：温度とキャッシュ保護 |
| --- | --- |
| ![RAID シミュレーター](images/simulator.png) | ![診断パネル](images/panel.png) |

ウィンドウは今のところロシア語です。パネルは保存済みレポートを表示し、ライブ計測ではありません。

## 含まれるもの

| 🧪 シミュレーター | 🩺 パネル | ⌨️ raidctl |
| --- | --- | --- |
| 16 台の仮想ディスクからアレイを組み、壊して復旧。すべてメモリ上で動作。 | Adaptec コントローラーの状態・温度・ファームウェア・16 レーンを読み取る。何も変更しない。 | 保存済みコントローラーレポートを JSON に変換し、スナップショットを保持。オフラインで動作。 |

## シミュレーターを試す

Windows では **`commands/windows/Simulator.cmd`** をダブルクリック。コントローラー・管理者権限・ダウンロードは不要。Windows 同梱の .NET Framework でビルドします。

1. ディスクにチェックを入れ、RAID レベルを選ぶ。
2. プランを計算：容量と許容故障数。
3. アレイを作成し、ディスクを右クリックして故障させる／交換する。

| RAID | ディスク | 許容故障 | 使用可能ディスク |
| --- | --- | --- | --- |
| 0 | 1 以上 | 0 | N |
| 1 | 2 | 1 | 1 |
| 5 | 3 以上 | 1 | N − 1 |
| 6 | 4 以上 | 2 | N − 2 |
| 10 | 4 以上・偶数 | ペアごとに 1 | N / 2 |
| 50 | 2+ × 3+ | グループごとに 1 | N − グループ数 |
| 60 | 2+ × 4+ | グループごとに 2 | N − 2 × グループ数 |

詳細なルール（ロシア語）：[シミュレーションガイド](SIMULATION.md)。

## コマンド

起動できるものはすべて [commands](../commands) フォルダーにあり、システム別に整理されています。

| Windows：ダブルクリック | 内容 |
| --- | --- |
| `Simulator.cmd` | RAID シミュレーター、どの PC でも安全 |
| `Panel.cmd` | 実機の Adaptec コントローラーを読む |
| `Raidctl.cmd` | 保存済みレポートを JSON に変換 |
| `maxView-password.cmd` | `maxview` アカウントを作成、または新パスワードを設定 |
| `maxView-open.cmd` | maxView のログインページを開く |
| `Build-and-check.cmd` | アプリをビルドして確認 |

| システム | レポートツール | テスト |
| --- | --- | --- |
| macOS | `sh commands/macos/raidctl.command` | `sh commands/macos/test.command` |
| Ubuntu など Linux | `sh commands/linux/raidctl.sh` | `sh commands/linux/test.sh` |

シミュレーターとパネルのウィンドウは Windows でのみ動作します。

## raidctl

![raidctl が保存済みコントローラーレポートを読む](demo.gif)

[Rust](https://www.rust-lang.org/tools/install) が必要です。他の依存はありません。引数なしではサンプルレポートを表示します。自分のものを読むには：

```sh
sh commands/linux/raidctl.sh inspect report.txt
```

Windows：`commands\windows\Raidctl.cmd inspect C:\reports\report.txt`。

| コマンド | 内容 |
| --- | --- |
| `inspect FILE` | 保存済み `GETCONFIG` レポートを JSON で出力 |
| `cache-import FILE` | シリアル番号を除いてレポートを保存 |
| `cache-show` | 最新スナップショットとその経過時間を表示 |
| `doctor` | このビルドでできることを一覧 |

## 実機コントローラー用パネル

1. Microchip から公式 **ARCCONF 3.07.23980** を入手し、`app/windows/vendor/arcconf` に置く（[手順](../app/windows/vendor/README.md)）。
2. `commands/windows/Panel.cmd` をダブルクリックし、管理者権限を許可。
3. **«Прочитать состояние»**（状態を読む）を押す。

パネルは読み取りのみで、自動ではポーリングせず、読み取りの繰り返しは 15 分に 1 回までです。起動時に ARCCONF の署名を検証します。

## maxView のパスワードをリセット

**maxView Storage Manager** は Adaptec コントローラー用のベンダー純正プログラムです。ブラウザーで `https://127.0.0.1:8443` を開き、ログインを求めます。このログインは**コントローラー／アレイ／ディスクのパスワードではなく Windows アカウント**です。忘れたパスワードは Windows で変更し、古いものは不要です。

`maxView-password.cmd` は `maxview` という専用アカウントに対してこれを行います：

1. `commands/windows/maxView-password.cmd` をダブルクリックし、管理者権限を許可。
2. 新パスワードを 2 回入力し **Change password and save** を押す。アカウントが未作成ならボタンは **Create maxview admin** になります。
3. maxView ページが開きます。`maxview` と新パスワードでサインイン。

```mermaid
flowchart LR
  A[maxView-password.cmd] --> B[Windows アカウント maxview]
  A --> C[この PC の .env]
  B --> D[maxView にサインイン]
```

- **このアカウントは PC 全体の管理者です。** 強いパスワードを選んでください。不要になったら管理者として `net user maxview /delete` を実行。
- 自分の Windows アカウント、アレイ、ディスク、ドライバーは変更されません。既に別の `maxview` があればツールは停止します。
- パスワードはプロジェクトフォルダーの `.env` に平文で保存されます。開けるのはあなた・システム・管理者のみで、Git は無視します。
- また忘れた？ `.env` の `MAXVIEW_PASSWORD` を見るか、ツールを再実行。
- それでもサインインできない？ Windows サービスで maxView Web サーバーと Redfish サーバーが動作しているか確認。新パスワードはそれらを起動しません。

シミュレーター・パネル・raidctl にこのパスワードは不要です。

## 技術スタック

| 部分 | 技術 |
| --- | --- |
| **Windows アプリ** | ![C#](https://img.shields.io/badge/C%23-512BD4?logo=dotnet&logoColor=white) ![.NET Framework](https://img.shields.io/badge/.NET%20Framework-512BD4?logo=dotnet&logoColor=white) ![WinForms](https://img.shields.io/badge/WinForms-0078D4) |
| **raidctl** | ![Rust](https://img.shields.io/badge/Rust-000000?logo=rust&logoColor=white) |
| **ツール** | ![PowerShell](https://img.shields.io/badge/PowerShell-5391FE) ![Make](https://img.shields.io/badge/Make-6D00CC?logo=gnu&logoColor=white) ![Adaptec ARCCONF](https://img.shields.io/badge/Adaptec%20ARCCONF-5A6472) |
| **品質** | ![cargo test](https://img.shields.io/badge/cargo%20test-000000?logo=rust&logoColor=white) |

## 構成

```text
commands/          起動するもの：windows, macos, linux
app/
  windows/         パネルとシミュレーター（C#）、PowerShell スクリプト
    vendor/        ARCCONF を置く場所、未同梱
  raidctl/         レポートツール（Rust）：Cargo.toml, src, tests
  assets/          アイコンとカバー
docs/              翻訳、画像、ガイド
```

## 制限

- コントローラー 1 台（ディスクなしの ASR81605ZQ）で確認済み。実ディスク入りのレポートは未検証。
- 実アレイの作成・削除、キャッシュ変更、ファームウェア更新は行いません。
- シミュレーターは容量と故障をモデル化し、速度や再構築時間はモデル化しません。

**次の予定：** Windows と Linux 共通のアプリ、物理ディスクのマップ、英語ウィンドウ。

## 作者とライセンス

Denis Gutsuliak（[d9911.org](https://d9911.org/)）、2026。コードとアート：[MIT](../LICENSE)。ARCCONF、maxView、ドライバー、ファームウェアはベンダーに帰属し同梱しません：[サードパーティー表示](THIRD-PARTY-NOTICES.md)。本プロジェクトは Microchip や Adaptec とは関係ありません。
