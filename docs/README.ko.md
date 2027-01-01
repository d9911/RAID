<div align="center">

# RAID Panel

**Adaptec 컨트롤러가 보고하는 내용을 확인하세요. 디스크를 위험에 빠뜨리지 않고 RAID를 연습하세요.**

읽기 전용 Windows 패널, 16개 디스크 시뮬레이터, 오프라인 명령줄 도구.

[English](../README.md) · [Русский](README.ru.md) · [Español](README.es.md) · [Português](README.pt.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [中文](README.zh.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [Українська](README.uk.md)

[![License MIT](https://img.shields.io/badge/License-MIT-22A669)](../LICENSE)
![Rust](https://img.shields.io/badge/Rust-000000?logo=rust&logoColor=white) ![C#](https://img.shields.io/badge/C%23-512BD4?logo=dotnet&logoColor=white) ![WinForms](https://img.shields.io/badge/WinForms-0078D4)

</div>

| 시뮬레이터: 한 디스크가 고장 난 미러 | 패널: 온도와 캐시 보호 |
| --- | --- |
| ![RAID 시뮬레이터](images/simulator.png) | ![진단 패널](images/panel.png) |

창은 현재 러시아어입니다. 패널은 실시간 측정이 아니라 저장된 보고서를 보여줍니다.

## 무엇이 들어 있나

| 🧪 시뮬레이터 | 🩺 패널 | ⌨️ raidctl |
| --- | --- | --- |
| 16개의 가상 디스크로 배열을 만들고, 고장 내고, 복구합니다. 모두 메모리에서 동작합니다. | Adaptec 컨트롤러의 상태, 온도, 펌웨어, 16개 레인을 읽습니다. 아무것도 변경하지 않습니다. | 저장된 컨트롤러 보고서를 JSON으로 변환하고 스냅샷을 보관합니다. 오프라인으로 동작합니다. |

## 시뮬레이터 사용해 보기

Windows에서 **`commands/windows/Simulator.cmd`** 를 더블클릭하세요. 컨트롤러, 관리자 권한, 다운로드가 필요 없습니다. Windows에 포함된 .NET Framework로 빌드됩니다.

1. 디스크를 선택하고 RAID 레벨을 고릅니다.
2. 계획 계산: 용량과 허용 고장 수.
3. 배열을 만든 뒤 디스크를 오른쪽 클릭하여 고장 내거나 교체합니다.

| RAID | 디스크 | 허용 고장 | 사용 가능 디스크 |
| --- | --- | --- | --- |
| 0 | 1개 이상 | 0 | N |
| 1 | 2 | 1 | 1 |
| 5 | 3개 이상 | 1 | N − 1 |
| 6 | 4개 이상 | 2 | N − 2 |
| 10 | 4개 이상, 짝수 | 쌍마다 1 | N / 2 |
| 50 | 2+ × 3+ | 그룹마다 1 | N − 그룹 수 |
| 60 | 2+ × 4+ | 그룹마다 2 | N − 2 × 그룹 수 |

자세한 규칙(러시아어): [시뮬레이션 가이드](SIMULATION.md).

## 명령

실행할 수 있는 모든 것은 [commands](../commands) 폴더에 시스템별로 정리되어 있습니다.

| Windows: 더블클릭 | 하는 일 |
| --- | --- |
| `Simulator.cmd` | RAID 시뮬레이터, 어떤 컴퓨터에서도 안전 |
| `Panel.cmd` | 실제 Adaptec 컨트롤러를 읽음 |
| `Raidctl.cmd` | 저장된 보고서를 JSON으로 변환 |
| `maxView-password.cmd` | `maxview` 계정 생성 또는 새 비밀번호 설정 |
| `maxView-open.cmd` | maxView 로그인 페이지 열기 |
| `Build-and-check.cmd` | 앱을 빌드하고 점검 |

| 시스템 | 보고서 도구 | 테스트 |
| --- | --- | --- |
| macOS | `sh commands/macos/raidctl.command` | `sh commands/macos/test.command` |
| Ubuntu 및 기타 Linux | `sh commands/linux/raidctl.sh` | `sh commands/linux/test.sh` |

시뮬레이터와 패널 창은 Windows에서만 동작합니다.

## raidctl

![raidctl가 저장된 컨트롤러 보고서를 읽음](demo.gif)

[Rust](https://www.rust-lang.org/tools/install)가 필요합니다. 다른 의존성은 없습니다. 인자 없이 실행하면 예제 보고서를 표시합니다. 자신의 보고서를 읽으려면:

```sh
sh commands/linux/raidctl.sh inspect report.txt
```

Windows: `commands\windows\Raidctl.cmd inspect C:\reports\report.txt`.

| 명령 | 하는 일 |
| --- | --- |
| `inspect FILE` | 저장된 `GETCONFIG` 보고서를 JSON으로 출력 |
| `cache-import FILE` | 일련번호 없이 보고서를 저장 |
| `cache-show` | 최신 스냅샷과 경과 시간을 표시 |
| `doctor` | 이 빌드가 할 수 있는 일을 나열 |

## 실제 컨트롤러용 패널

1. Microchip에서 공식 **ARCCONF 3.07.23980**을 받아 `app/windows/vendor/arcconf`에 넣습니다([안내](../app/windows/vendor/README.md)).
2. `commands/windows/Panel.cmd`를 더블클릭하고 관리자 권한을 허용합니다.
3. **«Прочитать состояние»**(상태 읽기)를 누릅니다.

패널은 읽기만 하며 스스로 폴링하지 않고, 읽기 반복은 최대 15분에 한 번입니다. 시작할 때 ARCCONF 서명을 확인합니다.

## maxView 비밀번호 재설정

**maxView Storage Manager**는 Adaptec 컨트롤러용 공급업체 프로그램입니다. 브라우저에서 `https://127.0.0.1:8443`으로 열리며 로그인을 요구합니다. 이 로그인은 컨트롤러·배열·디스크의 비밀번호가 아니라 **Windows 계정**입니다. 따라서 잊은 비밀번호는 Windows에서 변경하며, 예전 것은 필요하지 않습니다.

`maxView-password.cmd`는 `maxview`라는 별도 계정에 대해 이를 수행합니다:

1. `commands/windows/maxView-password.cmd`를 더블클릭하고 관리자 권한을 허용합니다.
2. 새 비밀번호를 두 번 입력하고 **Change password and save**를 누릅니다. 계정이 아직 없으면 버튼에 **Create maxview admin**이 표시됩니다.
3. maxView 페이지가 열립니다. `maxview`와 새 비밀번호로 로그인합니다.

```mermaid
flowchart LR
  A[maxView-password.cmd] --> B[Windows 계정 maxview]
  A --> C[이 컴퓨터의 .env]
  B --> D[maxView에 로그인]
```

- **이 계정은 컴퓨터 전체의 관리자입니다.** 강력한 비밀번호를 선택하세요. 더 이상 필요 없으면 관리자 권한으로 `net user maxview /delete`를 실행하세요.
- 자신의 Windows 계정, 배열, 디스크, 드라이버는 변경되지 않습니다. 이미 다른 `maxview` 계정이 있으면 도구가 중단됩니다.
- 비밀번호는 프로젝트 폴더의 `.env`에 평문으로 저장됩니다. 본인·시스템·관리자만 열 수 있으며 Git은 무시합니다.
- 또 잊으셨나요? `.env`의 `MAXVIEW_PASSWORD`를 보거나 도구를 다시 실행하세요.
- 여전히 로그인되지 않나요? Windows 서비스에서 maxView 웹 서버와 Redfish 서버가 실행 중인지 확인하세요. 새 비밀번호가 이들을 시작하지는 않습니다.

시뮬레이터, 패널, raidctl에는 이 비밀번호가 필요 없습니다.

## 기술 스택

| 부분 | 기술 |
| --- | --- |
| **Windows 앱** | ![C#](https://img.shields.io/badge/C%23-512BD4?logo=dotnet&logoColor=white) ![.NET Framework](https://img.shields.io/badge/.NET%20Framework-512BD4?logo=dotnet&logoColor=white) ![WinForms](https://img.shields.io/badge/WinForms-0078D4) |
| **raidctl** | ![Rust](https://img.shields.io/badge/Rust-000000?logo=rust&logoColor=white) |
| **도구** | ![PowerShell](https://img.shields.io/badge/PowerShell-5391FE) ![Make](https://img.shields.io/badge/Make-6D00CC?logo=gnu&logoColor=white) ![Adaptec ARCCONF](https://img.shields.io/badge/Adaptec%20ARCCONF-5A6472) |
| **품질** | ![cargo test](https://img.shields.io/badge/cargo%20test-000000?logo=rust&logoColor=white) |

## 구조

```text
commands/          실행하는 것: windows, macos, linux
app/
  windows/         패널과 시뮬레이터(C#), PowerShell 스크립트
    vendor/        ARCCONF를 두는 자리, 미포함
  raidctl/         보고서 도구(Rust): Cargo.toml, src, tests
  assets/          아이콘과 커버
docs/              번역, 이미지, 가이드
```

## 한계

- 컨트롤러 한 대(디스크 없는 ASR81605ZQ)로 확인했습니다. 실제 디스크가 있는 보고서는 테스트하지 않았습니다.
- 실제 배열을 만들거나 삭제하지 않고, 캐시를 바꾸지 않으며, 펌웨어를 업데이트하지 않습니다.
- 시뮬레이터는 용량과 고장을 모델링하며 속도나 재구성 시간은 모델링하지 않습니다.

**다음:** Windows와 Linux 공용 앱, 물리 디스크 지도, 영어 창.

## 작성자와 라이선스

Denis Gutsuliak([d9911.org](https://d9911.org/)), 2026. 코드와 아트워크: [MIT](../LICENSE). ARCCONF, maxView, 드라이버, 펌웨어는 공급업체 소유이며 포함되지 않습니다: [타사 고지](THIRD-PARTY-NOTICES.md). 이 프로젝트는 Microchip 또는 Adaptec와 제휴하지 않습니다.
