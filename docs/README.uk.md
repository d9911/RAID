<div align="center">

# RAID Panel

**Подивіться, що повідомляє ваш контролер Adaptec. Практикуйте RAID, не ризикуючи жодним диском.**

Панель Windows лише для читання, симулятор на 16 дисків і офлайн-інструмент командного рядка.

[English](../README.md) · [Русский](README.ru.md) · [Español](README.es.md) · [Português](README.pt.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [中文](README.zh.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [Українська](README.uk.md)

[![License MIT](https://img.shields.io/badge/License-MIT-22A669)](../LICENSE)
![Rust](https://img.shields.io/badge/Rust-000000?logo=rust&logoColor=white) ![C#](https://img.shields.io/badge/C%23-512BD4?logo=dotnet&logoColor=white) ![WinForms](https://img.shields.io/badge/WinForms-0078D4)

</div>

| Симулятор: дзеркало з одним несправним диском | Панель: температури та захист кешу |
| --- | --- |
| ![Симулятор RAID](images/simulator.png) | ![Панель діагностики](images/panel.png) |

Вікна наразі російською. Панель показує збережений звіт, а не живе зчитування.

## Що всередині

| 🧪 Симулятор | 🩺 Панель | ⌨️ raidctl |
| --- | --- | --- |
| Збирайте масиви з 16 віртуальних дисків, ламайте їх і відновлюйте. Усе в пам'яті. | Читає стан, температуру, прошивку та 16 ліній контролера Adaptec. Нічого не змінює. | Перетворює збережений звіт контролера на JSON і зберігає знімки. Працює офлайн. |

## Спробувати симулятор

У Windows двічі клацніть **`commands/windows/Simulator.cmd`**. Без контролера, прав адміністратора чи завантажень: він збирається за допомогою .NET Framework, що входить до Windows.

1. Позначте диски та оберіть рівень RAID.
2. Обчисліть план: місткість і дозволені відмови.
3. Створіть масив, потім правою кнопкою на диску зробіть його несправним або замініть.

| RAID | Диски | Дозволені відмови | Корисні диски |
| --- | --- | --- | --- |
| 0 | від 1 | 0 | N |
| 1 | 2 | 1 | 1 |
| 5 | від 3 | 1 | N − 1 |
| 6 | від 4 | 2 | N − 2 |
| 10 | від 4, парне | одна на пару | N / 2 |
| 50 | 2+ × 3+ | одна на групу | N − групи |
| 60 | 2+ × 4+ | дві на групу | N − 2 × групи |

Правила докладно (російською): [посібник із симуляції](SIMULATION.md).

## Команди

Усе, що можна запустити, — у теці [commands](../commands), упорядковане за системою.

| Windows: подвійний клік | Що робить |
| --- | --- |
| `Simulator.cmd` | симулятор RAID, безпечний для будь-якого комп'ютера |
| `Panel.cmd` | читає справжній контролер Adaptec |
| `Raidctl.cmd` | перетворює збережений звіт на JSON |
| `maxView-password.cmd` | створює обліковий запис `maxview` або задає новий пароль |
| `maxView-open.cmd` | відкриває сторінку входу maxView |
| `Build-and-check.cmd` | збирає застосунок і перевіряє його |

| Система | Інструмент звіту | Тести |
| --- | --- | --- |
| macOS | `sh commands/macos/raidctl.command` | `sh commands/macos/test.command` |
| Ubuntu та інші Linux | `sh commands/linux/raidctl.sh` | `sh commands/linux/test.sh` |

Вікна симулятора та панелі працюють лише у Windows.

## raidctl

![raidctl читає збережений звіт контролера](demo.gif)

Потрібен [Rust](https://www.rust-lang.org/tools/install). Інших залежностей немає. Без аргументів інструмент показує зразок звіту; щоб прочитати свій:

```sh
sh commands/linux/raidctl.sh inspect report.txt
```

У Windows: `commands\windows\Raidctl.cmd inspect C:\reports\report.txt`.

| Команда | Що робить |
| --- | --- |
| `inspect FILE` | друкує збережений звіт `GETCONFIG` як JSON |
| `cache-import FILE` | зберігає звіт без серійних номерів |
| `cache-show` | показує останній знімок і його вік |
| `doctor` | перелічує, що вміє ця збірка |

## Панель для справжнього контролера

1. Отримайте офіційний **ARCCONF 3.07.23980** від Microchip і покладіть його в `app/windows/vendor/arcconf` ([інструкції](../app/windows/vendor/README.md)).
2. Двічі клацніть `commands/windows/Panel.cmd` і надайте права адміністратора.
3. Натисніть **«Прочитать состояние»** (Прочитати стан).

Панель лише читає, ніколи не опитує сама й повторює зчитування щонайбільше раз на 15 хвилин. Під час запуску вона перевіряє підпис ARCCONF.

## Скинути пароль maxView

**maxView Storage Manager** — це програма виробника для контролерів Adaptec. Вона відкривається у браузері за `https://127.0.0.1:8443` і просить увійти. Цей вхід — **обліковий запис Windows**, а не пароль контролера, масиву чи дисків. Тож забутий пароль змінюють у Windows, а старий не потрібен.

`maxView-password.cmd` робить це для окремого облікового запису з ім'ям `maxview`:

1. Двічі клацніть `commands/windows/maxView-password.cmd` і надайте права адміністратора.
2. Двічі введіть новий пароль і натисніть **Change password and save**. Якщо запису ще немає, кнопка каже **Create maxview admin**.
3. Відкриється сторінка maxView. Увійдіть як `maxview` з новим паролем.

```mermaid
flowchart LR
  A[maxView-password.cmd] --> B[Обліковий запис Windows maxview]
  A --> C[.env на цьому комп'ютері]
  B --> D[Вхід до maxView]
```

- **Обліковий запис є адміністратором усього комп'ютера.** Оберіть надійний пароль. Якщо він більше не потрібен, виконайте `net user maxview /delete` як адміністратор.
- Ваш власний обліковий запис Windows, масиви, диски та драйвери не змінюються. Якщо запис `maxview` уже існує, інструмент зупиняється.
- Пароль зберігається у `.env` у теці проєкту як звичайний текст. Відкрити файл можете лише ви, система й адміністратори, а Git його ігнорує.
- Знову забули? Подивіться `MAXVIEW_PASSWORD` у `.env` або запустіть інструмент ще раз.
- Досі не вдається увійти? Перевірте, чи працюють вебсервер maxView і сервер Redfish у службах Windows. Новий пароль їх не запускає.

Симулятору, панелі та raidctl цей пароль не потрібен.

## Технологічний стек

| Частина | Технології |
| --- | --- |
| **Застосунок Windows** | ![C#](https://img.shields.io/badge/C%23-512BD4?logo=dotnet&logoColor=white) ![.NET Framework](https://img.shields.io/badge/.NET%20Framework-512BD4?logo=dotnet&logoColor=white) ![WinForms](https://img.shields.io/badge/WinForms-0078D4) |
| **raidctl** | ![Rust](https://img.shields.io/badge/Rust-000000?logo=rust&logoColor=white) |
| **Інструменти** | ![PowerShell](https://img.shields.io/badge/PowerShell-5391FE) ![Make](https://img.shields.io/badge/Make-6D00CC?logo=gnu&logoColor=white) ![Adaptec ARCCONF](https://img.shields.io/badge/Adaptec%20ARCCONF-5A6472) |
| **Якість** | ![cargo test](https://img.shields.io/badge/cargo%20test-000000?logo=rust&logoColor=white) |

## Структура

```text
commands/          що ви запускаєте: windows, macos, linux
app/
  windows/         панель і симулятор (C#), скрипти PowerShell
    vendor/        місце для ARCCONF, не включено
  raidctl/         інструмент звіту (Rust): Cargo.toml, src, tests
  assets/          значок і обкладинка
docs/              переклади, зображення, посібники
```

## Обмеження

- Перевірено з одним контролером, ASR81605ZQ без дисків. Звіти зі справжніми дисками не тестувалися.
- Не створює й не видаляє справжні масиви, не змінює кеш, не оновлює прошивку.
- Симулятор моделює місткість і відмови, а не швидкість чи час відновлення.

**Далі:** спільний застосунок для Windows і Linux, карта фізичних дисків, англійські вікна.

## Автор і ліцензія

Denis Gutsuliak ([d9911.org](https://d9911.org/)), 2026. Код і графіка: [MIT](../LICENSE). ARCCONF, maxView, драйвери та прошивка належать їхньому виробнику й не включені: [повідомлення третіх сторін](THIRD-PARTY-NOTICES.md). Цей проєкт не пов'язаний із Microchip чи Adaptec.
