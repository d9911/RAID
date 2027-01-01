<div align="center">

# RAID Panel

**查看你的 Adaptec 控制器报告了什么。练习 RAID，而不冒险损坏任何磁盘。**

一个只读的 Windows 面板、一个 16 盘模拟器，以及一个离线命令行工具。

[English](../README.md) · [Русский](README.ru.md) · [Español](README.es.md) · [Português](README.pt.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [中文](README.zh.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [Українська](README.uk.md)

[![License MIT](https://img.shields.io/badge/License-MIT-22A669)](../LICENSE)
![Rust](https://img.shields.io/badge/Rust-000000?logo=rust&logoColor=white) ![C#](https://img.shields.io/badge/C%23-512BD4?logo=dotnet&logoColor=white) ![WinForms](https://img.shields.io/badge/WinForms-0078D4)

</div>

| 模拟器：有一块盘故障的镜像 | 面板：温度与缓存保护 |
| --- | --- |
| ![RAID 模拟器](images/simulator.png) | ![诊断面板](images/panel.png) |

窗口目前为俄语。面板显示的是已保存的报告，而非实时读数。

## 包含什么

| 🧪 模拟器 | 🩺 面板 | ⌨️ raidctl |
| --- | --- | --- |
| 用 16 块虚拟盘组建阵列，使其故障并恢复。一切都在内存中。 | 读取某台 Adaptec 控制器的状态、温度、固件和 16 条通道。不做任何更改。 | 把已保存的控制器报告转成 JSON 并保留快照。离线工作。 |

## 试用模拟器

在 Windows 上，双击 **`commands/windows/Simulator.cmd`**。无需控制器、管理员权限或下载：它使用 Windows 自带的 .NET Framework 构建。

1. 勾选磁盘并选择一个 RAID 级别。
2. 计算方案：容量与允许的故障数。
3. 创建阵列，然后右键某块盘使其故障或替换。

| RAID | 磁盘 | 允许故障 | 可用磁盘 |
| --- | --- | --- | --- |
| 0 | 从 1 起 | 0 | N |
| 1 | 2 | 1 | 1 |
| 5 | 从 3 起 | 1 | N − 1 |
| 6 | 从 4 起 | 2 | N − 2 |
| 10 | 从 4 起，偶数 | 每对一块 | N / 2 |
| 50 | 2+ × 3+ | 每组一块 | N − 组数 |
| 60 | 2+ × 4+ | 每组两块 | N − 2 × 组数 |

详细规则（俄语）：[模拟指南](SIMULATION.md)。

## 命令

所有可启动的内容都在 [commands](../commands) 文件夹，按系统分类。

| Windows：双击 | 作用 |
| --- | --- |
| `Simulator.cmd` | RAID 模拟器，对任何电脑都安全 |
| `Panel.cmd` | 读取真实的 Adaptec 控制器 |
| `Raidctl.cmd` | 把已保存的报告转成 JSON |
| `maxView-password.cmd` | 创建 `maxview` 账户或设置新密码 |
| `maxView-open.cmd` | 打开 maxView 登录页 |
| `Build-and-check.cmd` | 构建并检查应用 |

| 系统 | 报告工具 | 测试 |
| --- | --- | --- |
| macOS | `sh commands/macos/raidctl.command` | `sh commands/macos/test.command` |
| Ubuntu 及其他 Linux | `sh commands/linux/raidctl.sh` | `sh commands/linux/test.sh` |

模拟器和面板的窗口仅在 Windows 上运行。

## raidctl

![raidctl 读取已保存的控制器报告](demo.gif)

你需要 [Rust](https://www.rust-lang.org/tools/install)。没有其他依赖。不带参数时，该工具显示示例报告；读取你自己的报告：

```sh
sh commands/linux/raidctl.sh inspect report.txt
```

在 Windows 上：`commands\windows\Raidctl.cmd inspect C:\reports\report.txt`。

| 命令 | 作用 |
| --- | --- |
| `inspect FILE` | 以 JSON 打印已保存的 `GETCONFIG` 报告 |
| `cache-import FILE` | 保存报告，但不含序列号 |
| `cache-show` | 显示最新快照及其时间 |
| `doctor` | 列出此构建能做什么 |

## 面向真实控制器的面板

1. 从 Microchip 获取官方 **ARCCONF 3.07.23980**，放入 `app/windows/vendor/arcconf`（[说明](../app/windows/vendor/README.md)）。
2. 双击 `commands/windows/Panel.cmd` 并允许管理员权限。
3. 按 **«Прочитать состояние»**（读取状态）。

面板只读取，从不自行轮询，且每 15 分钟最多重复一次读取。它在启动时校验 ARCCONF 的签名。

## 重置 maxView 密码

**maxView Storage Manager** 是厂商自带的 Adaptec 控制器程序。它在浏览器中以 `https://127.0.0.1:8443` 打开并要求登录。该登录是**一个 Windows 账户**，而非控制器、阵列或磁盘的密码。因此忘记的密码在 Windows 中更改，无需旧密码。

`maxView-password.cmd` 针对一个名为 `maxview` 的独立账户完成此操作：

1. 双击 `commands/windows/maxView-password.cmd` 并允许管理员权限。
2. 两次输入新密码并按 **Change password and save**。若账户尚不存在，按钮显示 **Create maxview admin**。
3. maxView 页面打开。以 `maxview` 和新密码登录。

```mermaid
flowchart LR
  A[maxView-password.cmd] --> B[Windows 账户 maxview]
  A --> C[本机 .env]
  B --> D[登录 maxView]
```

- **该账户是整台电脑的管理员。** 请选择强密码。不再需要时，以管理员身份运行 `net user maxview /delete`。
- 你自己的 Windows 账户、阵列、磁盘和驱动都不会被更改。若已有另一个名为 `maxview` 的账户，工具会停止。
- 密码以明文保存在项目文件夹的 `.env` 中。只有你、系统和管理员能打开该文件，Git 会忽略它。
- 又忘了？查看 `.env` 中的 `MAXVIEW_PASSWORD`，或再次运行工具。
- 仍无法登录？检查 maxView Web 服务器和 Redfish 服务器是否在 Windows 服务中运行。新密码不会启动它们。

模拟器、面板和 raidctl 都不需要此密码。

## 技术栈

| 部分 | 技术 |
| --- | --- |
| **Windows 应用** | ![C#](https://img.shields.io/badge/C%23-512BD4?logo=dotnet&logoColor=white) ![.NET Framework](https://img.shields.io/badge/.NET%20Framework-512BD4?logo=dotnet&logoColor=white) ![WinForms](https://img.shields.io/badge/WinForms-0078D4) |
| **raidctl** | ![Rust](https://img.shields.io/badge/Rust-000000?logo=rust&logoColor=white) |
| **工具** | ![PowerShell](https://img.shields.io/badge/PowerShell-5391FE) ![Make](https://img.shields.io/badge/Make-6D00CC?logo=gnu&logoColor=white) ![Adaptec ARCCONF](https://img.shields.io/badge/Adaptec%20ARCCONF-5A6472) |
| **质量** | ![cargo test](https://img.shields.io/badge/cargo%20test-000000?logo=rust&logoColor=white) |

## 结构

```text
commands/          可启动的内容：windows、macos、linux
app/
  windows/         面板与模拟器（C#）、PowerShell 脚本
    vendor/        放置 ARCCONF 的位置，不包含在内
  raidctl/         报告工具（Rust）：Cargo.toml、src、tests
  assets/          图标与封面
docs/              翻译、图片、指南
```

## 限制

- 仅用一台控制器（无盘的 ASR81605ZQ）测试过。含真实磁盘的报告尚未测试。
- 不创建或删除真实阵列，不更改缓存，不更新固件。
- 模拟器建模容量与故障，而非速度或重建时间。

**下一步：** Windows 与 Linux 的统一应用、物理磁盘图、英文窗口。

## 作者与许可

Denis Gutsuliak（[d9911.org](https://d9911.org/)），2026。代码与美术：[MIT](../LICENSE)。ARCCONF、maxView、驱动和固件归其厂商所有，不包含在内：[第三方声明](THIRD-PARTY-NOTICES.md)。本项目与 Microchip 或 Adaptec 无关联。
