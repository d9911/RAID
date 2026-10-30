# RAID Panel

<img src="assets/icon.svg" alt="RAID Panel icon" width="112">

[English](README.en.md) · [Русский](README.md) · [Español](README.es.md)

![Rust 2021](https://img.shields.io/badge/Rust-2021-000000?logo=rust&logoColor=white)
![UI C# / WinForms](https://img.shields.io/badge/UI-C%23%20%2F%20WinForms-512BD4?logo=dotnet&logoColor=white)
![CLI Offline reports](https://img.shields.io/badge/CLI-Offline%20reports-4472C4)
[![License MIT](https://img.shields.io/badge/License-MIT-22A669)](LICENSE)

Read-only diagnostics and a separate RAID simulator.

<details>
<summary>Contents</summary>

[Features](#readme-features) · [Technology stack](#readme-stack) · [Quick start](#readme-start) · [Read-only hardware diagnostics](#readme-detail-01) · [Separate simulation](#readme-detail-02) · [Initial Rust core and roadmap](#readme-detail-03) · [Optional maxView tools](#readme-detail-04) · [Layout and limitations](#readme-detail-05) · [License and distribution](#readme-detail-06) · [Simple platform launch](#readme-detail-07) · [Author](#readme-author) · [License](#readme-license)

</details>

<a id="readme-preview"></a>

![RAID — Preview](docs/images/preview.png)

Actual WinForms simulator window with test data. No physical disks or controller are used.

<a id="readme-features"></a>

## Features

| Feature | Behavior |
| --- | --- |
| Hardware diagnostics | Windows panel reads ARCCONF reports; no automatic polling |
| Simulation | Separate in-memory virtual disk model |
| Offline CLI | Rust parses saved controller reports |

<a id="readme-stack"></a>

## Technology stack

| Component | Implementation | Source |
| --- | --- | --- |
| Interface | C# / .NET Framework / WinForms | [RaidPanel.cs](src/RaidPanel.cs) |
| Core | Rust 2021; offline raidctl CLI; no external crates | [Cargo.toml](Cargo.toml) |
| Simulation | Virtual disks in memory; no physical writes | [RaidPanel.cs](src/RaidPanel.cs) |
| Tools | PowerShell / Adaptec ARCCONF | [Build.ps1](scripts/Build.ps1) |

<a id="readme-start"></a>

## Quick start

| System | Start |
| --- | --- |
| Windows | `Start.bat` |
| macOS | `sh Start.command` |
| Ubuntu | `sh start.sh` |

Read [launcher modes and prerequisites](docs/PORTABLE-START.md) before starting. macOS native execution remains unverified.

Windows opens the simulator; POSIX runs the offline Rust fixture CLI. Neither is a new hardware check.

Windows desktop application: C#, .NET Framework and WinForms, with an initial Rust reporting core. Double-click **Start.cmd** to build when necessary and open the panel through UAC. **Build.cmd** builds and verifies saved-fixture parsing, the simulation model and both window renderings without querying a controller. The panel does not need a maxView account, server or listening port. The current GUI is Russian.

<a id="readme-detail-01"></a>

## Read-only hardware diagnostics

Press **«Прочитать состояние»** (Read status) for a manual GETCONFIG query to controller 1 using the tested standalone official ARCCONF **3.07.23980**. Do not substitute the CLI bundled with maxView. Drivers, services, firmware and RAID settings are not changed by the panel.

The interface reports controller status, temperature, mode, firmware and PHY limit; connector/lane rows include CN0–CN3, Channel ID, Device ID and PHY, plus the full controller response. The Sensors / cache protection tab separates controller and AFM/supercap temperatures and only associates a reported threshold with its source. Backup status, charge, health and voltage appear when available. Rust JSON includes sensors/backup_unit. See [hardware and sensors](docs/HARDWARE-AND-SENSORS.md).

One panel instance; no automatic polling. Repeat reads in an instance are limited to once every 15 minutes. This does not block independent ARCCONF queries made by other applications.

<a id="readme-detail-02"></a>

## Separate simulation

**Simulate.cmd** opens the simulator without UAC, ARCCONF or physical disks. Sixteen in-memory disks support planning RAID 0/1/5/6/10/50/60, virtual creation, failure and recovery. Select slots, adjust free-disk sizes, choose a RAID level/name and groups for RAID50/60, calculate the plan, then explicitly create in simulation. Right-click an assigned disk for failure or replacement/recovery. Closing the window discards all simulation state.

This is a configuration and failure model, not a block device: no files, partitions, disk images, shared folders or real hardware changes. Rebuilds are instantaneous; duration/performance is not modeled. It is not evidence that physical array workflows work. Details: [simulation guide](docs/SIMULATION.md).

<a id="readme-detail-03"></a>

## Initial Rust core and roadmap

[Roadmap](docs/PLAN.md) covers Windows/Ubuntu, caching, array management, SMB/Samba and Proxmox; these are planned areas, not completed features. [Research and licensing](docs/RESEARCH.md).

The dependency-free Rust **raidctl** parses saved GETCONFIG reports without network access or RAID changes. Its monitoring cache at `data/cache` is not controller write-back cache. Imported reports have `live=false`, an unknown measurement time and age measured from import.

On Windows without Make:

```powershell
.\Tasks.cmd doctor
.\Tasks.cmd inspect
.\Tasks.cmd cache-import
.\Tasks.cmd cache-show
.\Tasks.cmd test
```

With no input path, inspect/cache-import use the sanitized fixture: a demonstration, not a fresh measurement. For your own report:

```powershell
.\Tasks.cmd cache-import -InputFile 'C:\reports\controller.txt'
```

With Rust and GNU Make installed (Windows/Ubuntu target workflow):

```sh
make help
make build
make test
make inspect INPUT=tests/fixtures/controller-empty.txt
make cache-import INPUT=tests/fixtures/controller-empty.txt
make cache-show
```

Cargo runs offline/frozen; install the toolchain beforehand. The Makefile does not install Make, Rust or drivers or download dependencies. Rust CLI build/execution, 10 tests and cache round-trip have been checked on Windows. Ubuntu build and execution through GNU Make remain unverified; no Ubuntu GUI exists.

<a id="readme-detail-04"></a>

## Optional maxView tools

**Configure-MaxView-Account.cmd** opens an explicit local Windows administrator account setup for `maxview`, with two masked password fields and UAC. This account is an administrator for all of Windows. It does not change your main account or save passwords in the project. An account previously created by the tool can have its password reset after confirmation. **Open-MaxView.cmd** opens the installed maxView login page. These tools are separate from read-only diagnostics; ordinary panel use does not require account creation.

<a id="readme-detail-05"></a>

## Layout and limitations

- `src/RaidPanel.cs`: Windows GUI; `src/lib.rs` and `src/main.rs`: Rust parser/CLI/cache.
- `scripts/`: build and launch; Open-Portable-Panel.cmd belongs to a separate USB kit layout.
- `vendor/arcconf/`: ignored local official CLI, DLLs and vendor license; obtain separately.
- `tests/fixtures/`: sanitized saved controller response.
- `bin/`: generated EXE and verification images; `assets/`: original artwork and ICO generator.
- `docs/`: design history, diagnostics and limits.

This is an initial monitoring panel plus a separate simulator, not a full maxView replacement. Real array creation/deletion, cache management, drive testing and firmware updates are not implemented. Physical drives were not connected for the documented hardware checks; attached-drive and real array workflows remain unverified. The build is unsigned; vendor CLI signature is checked at startup. Virtual disks do not emulate physical Adaptec ports. VM/DSM/Ubuntu work belongs to the separate vm-lab project.

[Current status](docs/STATUS.md) · [History](docs/HISTORY.md). Icon integration was checked with fixture-only Windows build/render checks; this is not a new hardware health reading.

<a id="readme-detail-06"></a>

## License and distribution

Original project code, artwork and documentation: [MIT](LICENSE), Copyright (c) 2026 **[d9911](https://github.com/d9911)**. Preserve the copyright notice and license when distributing substantial copies or binaries. Commercial use and closed derivatives are permitted.

**ARCCONF, vendor DLLs, maxView, drivers and firmware are not MIT and must not be bundled on the authority of this project's license.** Obtain them separately under vendor terms; [third-party notices](THIRD-PARTY-NOTICES.md). Windows builds copy LICENSE and THIRD-PARTY-NOTICES.md alongside the EXE. No GitHub publication is claimed.

<a id="readme-detail-07"></a>

## Simple platform launch

Windows: `Start.bat`. macOS: `sh Start.command`. Ubuntu: `sh start.sh`. Modes, prerequisites and exceptions: [launcher guide](docs/PORTABLE-START.md).

<a id="readme-author"></a>

## Author

[d9911](https://github.com/d9911) · [d9911.org](https://d9911.org).

<a id="readme-license"></a>

## License

Original project code: **[MIT](LICENSE)**. See the complete terms in the license file.

Third-party tools, drivers and OS images retain their own licenses.
