<div align="center">
  <img src="app/assets/icon.svg" width="104" height="104" alt="RAID Panel">

  # RAID Panel

  **See what your Adaptec controller reports. Practise RAID without risking a disk.**

  A read-only Windows panel, a 16-disk simulator and an offline command-line tool.

  [English](README.md) · [Русский](docs/README.ru.md) · [Español](docs/README.es.md) · [Português](docs/README.pt.md) · [Deutsch](docs/README.de.md) · [Français](docs/README.fr.md) · [中文](docs/README.zh.md) · [日本語](docs/README.ja.md) · [한국어](docs/README.ko.md) · [हिन्दी](docs/README.hi.md) · [Українська](docs/README.uk.md)

  [![Try the simulator](https://img.shields.io/badge/Try%20the%20simulator-Simulator.cmd-6fd9c4?style=for-the-badge&labelColor=171923)](#try-the-simulator)
  [![License MIT](https://img.shields.io/badge/License-MIT-22A669)](LICENSE)

  ![Rust](https://img.shields.io/badge/Rust-000000?logo=rust&logoColor=white) ![C#](https://img.shields.io/badge/C%23-512BD4?logo=dotnet&logoColor=white) ![WinForms](https://img.shields.io/badge/WinForms-0078D4)

</div>

| Simulator: a mirror with one failed disk | Panel: temperatures and cache protection |
| --- | --- |
| ![RAID simulator](docs/images/simulator.png) | ![Diagnostics panel](docs/images/panel.png) |

<sub>The windows are in Russian for now. The panel shows a saved report, not a live reading.</sub>

## What is inside

| 🧪 Simulator | 🩺 Panel | ⌨️ raidctl |
| --- | --- | --- |
| Build arrays from 16 virtual disks, break them and recover. Everything lives in memory. | Reads status, temperature, firmware and 16 lanes of an Adaptec controller. Changes nothing. | Turns a saved controller report into JSON and keeps snapshots. Works offline. |

## Try the simulator

On Windows, double-click **`commands/windows/Simulator.cmd`**. No controller, no administrator rights and no downloads: it builds with the .NET Framework that comes with Windows.

1. Tick the disks and choose a RAID level.
2. Calculate the plan: capacity and allowed failures.
3. Create the array, then right-click a disk to fail or replace it.

| RAID | Disks | Failures allowed | Usable disks |
| --- | --- | --- | --- |
| 0 | from 1 | 0 | N |
| 1 | 2 | 1 | 1 |
| 5 | from 3 | 1 | N − 1 |
| 6 | from 4 | 2 | N − 2 |
| 10 | from 4, even | one per pair | N / 2 |
| 50 | 2+ × 3+ | one per group | N − groups |
| 60 | 2+ × 4+ | two per group | N − 2 × groups |

The rules in detail (in Russian): [simulation guide](docs/SIMULATION.md).

## Commands

Everything you can start is in the [commands](commands) folder, sorted by system.

| Windows: double-click | What it does |
| --- | --- |
| `Simulator.cmd` | RAID simulator, safe for any computer |
| `Panel.cmd` | reads a real Adaptec controller |
| `Raidctl.cmd` | turns a saved report into JSON |
| `maxView-password.cmd` | creates the `maxview` account or sets a new password |
| `maxView-open.cmd` | opens the maxView login page |
| `Build-and-check.cmd` | builds the app and checks it |

| System | Report tool | Tests |
| --- | --- | --- |
| macOS | `sh commands/macos/raidctl.command` | `sh commands/macos/test.command` |
| Ubuntu and other Linux | `sh commands/linux/raidctl.sh` | `sh commands/linux/test.sh` |

The windows of the simulator and the panel work only on Windows.

## raidctl

![raidctl reads a saved controller report](docs/demo.gif)

You need [Rust](https://www.rust-lang.org/tools/install). There are no other dependencies. Without arguments the tool shows the sample report; to read your own:

```sh
sh commands/linux/raidctl.sh inspect report.txt
```

On Windows: `commands\windows\Raidctl.cmd inspect C:\reports\report.txt`.

| Command | What it does |
| --- | --- |
| `inspect FILE` | prints a saved `GETCONFIG` report as JSON |
| `cache-import FILE` | saves the report without serial numbers |
| `cache-show` | shows the latest snapshot and its age |
| `doctor` | lists what this build can do |

## Panel for a real controller

1. Get the official **ARCCONF 3.07.23980** from Microchip and put it in `app/windows/vendor/arcconf` ([instructions](app/windows/vendor/README.md)).
2. Double-click `commands/windows/Panel.cmd` and allow administrator rights.
3. Press **«Прочитать состояние»** (Read status).

The panel only reads, never polls by itself, and repeats a reading no more than once in 15 minutes. It checks the signature of ARCCONF at start.

## Reset the maxView password

**maxView Storage Manager** is the vendor's own program for Adaptec controllers. It opens in the browser at `https://127.0.0.1:8443` and asks for a login. That login is **a Windows account**, not a password of the controller, the array or the disks. So a forgotten password is changed in Windows, and the old one is not needed.

`maxView-password.cmd` does it for a separate account named `maxview`:

1. Double-click `commands/windows/maxView-password.cmd` and allow administrator rights.
2. Type a new password twice and press **Change password and save**. If the account does not exist yet, the button says **Create maxview admin**.
3. The maxView page opens. Sign in as `maxview` with the new password.

```mermaid
flowchart LR
  A[maxView-password.cmd] --> B[Windows account maxview]
  A --> C[.env on this computer]
  B --> D[Sign in to maxView]
```

- **The account is an administrator of the whole computer.** Choose a strong password. If you no longer need it, run `net user maxview /delete` as administrator.
- Your own Windows account, the arrays, the disks and the drivers are not changed. If another account is already called `maxview`, the tool stops.
- The password is saved in `.env` in the project folder, as plain text. Only you, the system and administrators can open the file, and Git ignores it.
- Forgot it again? Look at `MAXVIEW_PASSWORD` in `.env`, or run the tool once more.
- Still cannot sign in? Check that the maxView web server and Redfish server are running in Windows Services. A new password does not start them.

The simulator, the panel and raidctl do not need this password.

## Tech stack

| Part | Technologies |
| --- | --- |
| **Windows app** | ![C#](https://img.shields.io/badge/C%23-512BD4?logo=dotnet&logoColor=white) ![.NET Framework](https://img.shields.io/badge/.NET%20Framework-512BD4?logo=dotnet&logoColor=white) ![WinForms](https://img.shields.io/badge/WinForms-0078D4) |
| **raidctl** | ![Rust](https://img.shields.io/badge/Rust-000000?logo=rust&logoColor=white) |
| **Tools** | ![PowerShell](https://img.shields.io/badge/PowerShell-5391FE) ![Make](https://img.shields.io/badge/Make-6D00CC?logo=gnu&logoColor=white) ![Adaptec ARCCONF](https://img.shields.io/badge/Adaptec%20ARCCONF-5A6472) |
| **Quality** | ![cargo test](https://img.shields.io/badge/cargo%20test-000000?logo=rust&logoColor=white) |

## Structure

```text
commands/          what you start: windows, macos, linux
app/
  windows/         panel and simulator (C#), PowerShell scripts
    vendor/        place for ARCCONF, not included
  raidctl/         report tool (Rust): Cargo.toml, src, tests
  assets/          icon and cover
docs/              translations, pictures, guides
```

## Limits

- Checked with one controller, an ASR81605ZQ without disks. Reports with real disks have not been tested.
- It does not create or delete real arrays, change the cache or update firmware.
- The simulator models capacity and failures, not speed or rebuild time.

**Next:** one shared app for Windows and Linux, a map of physical disks, English windows.

## Author and license

Denis Gutsuliak ([d9911.org](https://d9911.org/)), 2026. Code and artwork: [MIT](LICENSE). ARCCONF, maxView, drivers and firmware belong to their vendor and are not included: [third-party notices](docs/THIRD-PARTY-NOTICES.md). This project is not affiliated with Microchip or Adaptec.
