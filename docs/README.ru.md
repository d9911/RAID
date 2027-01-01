<div align="center">
  <img src="../app/assets/icon.svg" width="104" height="104" alt="RAID Panel">

  # RAID Panel

  **Посмотрите, что сообщает контроллер Adaptec. Потренируйтесь с RAID без риска для дисков.**

  Панель Windows только для чтения, симулятор на 16 дисков и программа для командной строки.

  [English](../README.md) · [Русский](README.ru.md) · [Español](README.es.md) · [Português](README.pt.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [中文](README.zh.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [Українська](README.uk.md)

  [![Открыть симулятор](https://img.shields.io/badge/%D0%9E%D1%82%D0%BA%D1%80%D1%8B%D1%82%D1%8C%20%D1%81%D0%B8%D0%BC%D1%83%D0%BB%D1%8F%D1%82%D0%BE%D1%80-Simulator.cmd-6fd9c4?style=for-the-badge&labelColor=171923)](#попробовать-симулятор)
  [![License MIT](https://img.shields.io/badge/License-MIT-22A669)](../LICENSE)

  ![Rust](https://img.shields.io/badge/Rust-000000?logo=rust&logoColor=white) ![C#](https://img.shields.io/badge/C%23-512BD4?logo=dotnet&logoColor=white) ![WinForms](https://img.shields.io/badge/WinForms-0078D4)

</div>

| Симулятор: зеркало с отказавшим диском | Панель: температуры и защита кэша |
| --- | --- |
| ![Симулятор RAID](images/simulator.png) | ![Панель диагностики](images/panel.png) |

<sub>На панели сохранённый отчёт, а не текущие показания.</sub>

## Что внутри

| 🧪 Симулятор | 🩺 Панель | ⌨️ raidctl |
| --- | --- | --- |
| Собирайте массивы из 16 виртуальных дисков, ломайте и восстанавливайте. Всё только в памяти. | Читает состояние, температуру, прошивку и 16 линий контроллера Adaptec. Ничего не меняет. | Превращает сохранённый отчёт контроллера в JSON и хранит снимки. Работает без сети. |

## Попробовать симулятор

В Windows дважды щёлкните **`commands/windows/Simulator.cmd`**. Не нужны ни контроллер, ни права администратора, ни загрузки: сборка идёт на .NET Framework из состава Windows.

1. Отметьте диски и выберите уровень RAID.
2. Рассчитайте план: ёмкость и допустимые отказы.
3. Создайте массив, затем правой кнопкой «сломайте» или замените диск.

| RAID | Дисков | Допустимо отказов | Полезных дисков |
| --- | --- | --- | --- |
| 0 | от 1 | 0 | N |
| 1 | 2 | 1 | 1 |
| 5 | от 3 | 1 | N − 1 |
| 6 | от 4 | 2 | N − 2 |
| 10 | от 4, чётное число | один в паре | N / 2 |
| 50 | 2+ × 3+ | один в группе | N − число групп |
| 60 | 2+ × 4+ | два в группе | N − 2 × число групп |

Все правила: [инструкция к симулятору](SIMULATION.md).

## Команды

Всё, что можно запустить, лежит в папке [commands](../commands), отдельно для каждой системы.

| Windows: двойной щелчок | Что делает |
| --- | --- |
| `Simulator.cmd` | симулятор RAID, безопасен для любого компьютера |
| `Panel.cmd` | читает настоящий контроллер Adaptec |
| `Raidctl.cmd` | превращает сохранённый отчёт в JSON |
| `maxView-password.cmd` | создаёт учётную запись `maxview` или задаёт ей новый пароль |
| `maxView-open.cmd` | открывает страницу входа maxView |
| `Build-and-check.cmd` | собирает программу и проверяет её |

| Система | Чтение отчёта | Тесты |
| --- | --- | --- |
| macOS | `sh commands/macos/raidctl.command` | `sh commands/macos/test.command` |
| Ubuntu и другие Linux | `sh commands/linux/raidctl.sh` | `sh commands/linux/test.sh` |

Окна симулятора и панели работают только в Windows.

## raidctl

![raidctl читает сохранённый отчёт контроллера](demo.gif)

Нужен [Rust](https://www.rust-lang.org/tools/install). Других зависимостей нет. Без параметров программа показывает пример, а свой отчёт читается так:

```sh
sh commands/linux/raidctl.sh inspect report.txt
```

В Windows: `commands\windows\Raidctl.cmd inspect C:\reports\report.txt`.

| Команда | Что делает |
| --- | --- |
| `inspect ФАЙЛ` | печатает сохранённый отчёт `GETCONFIG` в JSON |
| `cache-import ФАЙЛ` | сохраняет отчёт без серийных номеров |
| `cache-show` | показывает последний снимок и его возраст |
| `doctor` | перечисляет возможности этой сборки |

## Панель для настоящего контроллера

1. Возьмите у Microchip официальный **ARCCONF 3.07.23980** и положите в `app/windows/vendor/arcconf` ([инструкция](../app/windows/vendor/README.md)).
2. Дважды щёлкните `commands/windows/Panel.cmd` и разрешите права администратора.
3. Нажмите **«Прочитать состояние»**.

Панель только читает, сама контроллер не опрашивает и повторяет чтение не чаще раза в 15 минут. Подпись ARCCONF проверяется при запуске.

## Сбросить пароль maxView

**maxView Storage Manager** — программа самого производителя для контроллеров Adaptec. Она открывается в браузере по адресу `https://127.0.0.1:8443` и просит войти. Этот вход — **учётная запись Windows**, а не пароль контроллера, массива или дисков. Поэтому забытый пароль меняется в Windows, и старый знать не нужно.

`maxView-password.cmd` делает это для отдельной учётной записи `maxview`:

1. Дважды щёлкните `commands/windows/maxView-password.cmd` и разрешите права администратора.
2. Введите новый пароль два раза и нажмите **Change password and save**. Если учётной записи ещё нет, кнопка называется **Create maxview admin**.
3. Откроется страница maxView. Войдите как `maxview` с новым паролем.

```mermaid
flowchart LR
  A[maxView-password.cmd] --> B[Учётная запись Windows maxview]
  A --> C[Файл .env на этом компьютере]
  B --> D[Вход в maxView]
```

- **Эта учётная запись — администратор всего компьютера.** Задайте надёжный пароль. Если она больше не нужна, выполните от имени администратора `net user maxview /delete`.
- Ваша учётная запись Windows, массивы, диски и драйверы не меняются. Если имя `maxview` уже занято чужой записью, программа остановится.
- Пароль сохраняется в файле `.env` в папке проекта обычным текстом. Открыть файл могут только вы, система и администраторы, в Git он не попадает.
- Снова забыли? Посмотрите `MAXVIEW_PASSWORD` в `.env` или запустите программу ещё раз.
- Войти всё равно не получается? Проверьте в «Службах» Windows, что работают веб-сервер maxView и Redfish Server. Новый пароль их не запускает.

Симулятору, панели и raidctl этот пароль не нужен.

## Технологии

| Часть | Технологии |
| --- | --- |
| **Программа Windows** | ![C#](https://img.shields.io/badge/C%23-512BD4?logo=dotnet&logoColor=white) ![.NET Framework](https://img.shields.io/badge/.NET%20Framework-512BD4?logo=dotnet&logoColor=white) ![WinForms](https://img.shields.io/badge/WinForms-0078D4) |
| **raidctl** | ![Rust](https://img.shields.io/badge/Rust-000000?logo=rust&logoColor=white) |
| **Инструменты** | ![PowerShell](https://img.shields.io/badge/PowerShell-5391FE) ![Make](https://img.shields.io/badge/Make-6D00CC?logo=gnu&logoColor=white) ![Adaptec ARCCONF](https://img.shields.io/badge/Adaptec%20ARCCONF-5A6472) |
| **Проверки** | ![cargo test](https://img.shields.io/badge/cargo%20test-000000?logo=rust&logoColor=white) |

## Структура

```text
commands/          то, что запускается: windows, macos, linux
app/
  windows/         панель и симулятор (C#), скрипты PowerShell
    vendor/        место для ARCCONF, сам он не входит
  raidctl/         чтение отчётов (Rust): Cargo.toml, src, tests
  assets/          иконка и обложка
docs/              переводы, картинки, инструкции
```

## Ограничения

- Проверено на одном контроллере ASR81605ZQ без дисков. Отчёты с настоящими дисками не проверялись.
- Настоящие массивы не создаёт и не удаляет, кэш и прошивку не меняет.
- Симулятор считает ёмкость и отказы, но не скорость и не время восстановления.

**Дальше:** одно приложение для Windows и Linux, карта физических дисков, английские окна.

## Автор и лицензия

Denis Gutsuliak ([d9911.org](https://d9911.org/)), 2026. Код и рисунки: [MIT](../LICENSE). ARCCONF, maxView, драйверы и прошивка принадлежат производителю и сюда не входят: [сторонние компоненты](THIRD-PARTY-NOTICES.md). Проект не связан с Microchip и Adaptec.
