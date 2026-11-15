# RAID Panel

<img src="assets/icon.svg" alt="RAID Panel icon" width="112">

[English](README.en.md) · [Русский](README.md) · [Español](README.es.md)

![Rust 2021](https://img.shields.io/badge/Rust-2021-000000?logo=rust&logoColor=white)
![UI C# / WinForms](https://img.shields.io/badge/UI-C%23%20%2F%20WinForms-512BD4?logo=dotnet&logoColor=white)
![CLI Offline reports](https://img.shields.io/badge/CLI-Offline%20reports-4472C4)
[![License MIT](https://img.shields.io/badge/License-MIT-22A669)](LICENSE)

Диагностика только для чтения и отдельный симулятор RAID.

<details>
<summary>Содержание</summary>

[Возможности](#readme-features) · [Стек технологий](#readme-stack) · [Быстрый запуск](#readme-start) · [План и новое общее ядро](#readme-detail-01) · [Структура](#readme-detail-02) · [Что уже работает](#readme-detail-03) · [Ограничения](#readme-detail-04) · [Лицензия и авторство](#readme-detail-05) · [Простой запуск по системам](#readme-detail-06) · [Автор](#readme-author) · [Лицензия](#readme-license)

</details>

<a id="readme-preview"></a>

![RAID — Как выглядит приложение](docs/images/preview.png)

Окно WinForms-симулятора на тестовых данных. Физические диски и контроллер не используются.

<a id="readme-features"></a>

Для самостоятельной смены пароля maxView запустите
[`Change-MaxView-Password.cmd`](Change-MaxView-Password.cmd), подтвердите UAC и
введите новый пароль дважды. После подтверждения он сохранится в локальной
игнорируемой `.env` с ограниченными правами Windows. Пароль не передаётся
аргументом команды. Существующий `Configure-MaxView-Account.cmd` открывает то же окно.

## Возможности

| Возможность | Поведение |
| --- | --- |
| Диагностика | Windows-панель читает ARCCONF; без автоматического опроса |
| Симуляция | Отдельная модель виртуальных дисков в памяти |
| Офлайн CLI | Rust разбирает сохранённые отчёты контроллера |

<a id="readme-stack"></a>

## Стек технологий

| Компонент | Реализация | Источник |
| --- | --- | --- |
| Интерфейс | C# / .NET Framework / WinForms | [RaidPanel.cs](src/RaidPanel.cs) |
| Ядро | Rust 2021; автономный CLI raidctl; без внешних crates | [Cargo.toml](Cargo.toml) |
| Симуляция | Виртуальные диски в памяти; без записи на физические диски | [RaidPanel.cs](src/RaidPanel.cs) |
| Инструменты | PowerShell / Adaptec ARCCONF | [Build.ps1](scripts/Build.ps1) |

<a id="readme-start"></a>

## Быстрый запуск

| Система | Запуск |
| --- | --- |
| Windows | `Start.bat` |
| macOS | `sh Start.command` |
| Ubuntu | `sh start.sh` |

Перед запуском прочитайте [режимы и требования](docs/PORTABLE-START.md). Запуск на настоящем Mac не проверен.

Windows открывает симулятор; POSIX запускает Rust CLI на сохранённом примере. Это не новая аппаратная проверка.

Основной проект: `01-main\RAID`. Windows, C#, .NET Framework,
WinForms. Двойной щелчок **Start.cmd** собирает при необходимости и открывает
панель через UAC. **Build.cmd** выполняет сборку и проверки без опроса контроллера.
Никакого логина maxView, сервера или открытого порта для панели не требуется.

**Simulate.cmd** запускает отдельный симулятор без UAC: 16 тестовых дисков,
планирование RAID 0/1/5/6/10/50/60, создание в памяти, отказ и восстановление.
Инструкция: [docs/SIMULATION.md](docs/SIMULATION.md). Реальные носители не меняются.

**Configure-MaxView-Account.cmd** открывает окно создания локального администратора
`maxview` с вводом пароля дважды. Нужен UAC. Это администратор всей Windows;
основной пользователь не меняется. Пароли не сохраняются в проекте. Если созданная
этим инструментом учётная запись уже есть, доступен явный сброс её пароля с подтверждением.
**Open-MaxView.cmd** просто открывает страницу входа установленного maxView.

<a id="readme-detail-01"></a>

## План и новое общее ядро

Полный план Windows/Ubuntu, кэша, управления массивами, SMB/Samba и Proxmox:
**[docs/PLAN.md](docs/PLAN.md)**. Найденные открытые решения и лицензии:
[docs/RESEARCH.md](docs/RESEARCH.md).

Добавлено начальное ядро **Rust / raidctl** без внешних crates. Работает с
сохранёнными GETCONFIG, не обращается в сеть и не меняет RAID. Кэш мониторинга
не является write-back кэшем контроллера. Он хранится в `data/cache`, не в Git.
Импорт имеет `live=false`, время измерения неизвестно, возраст считается от импорта.

Без Make на Windows:

```powershell
.\Tasks.cmd doctor
.\Tasks.cmd inspect
.\Tasks.cmd cache-import
.\Tasks.cmd cache-show
.\Tasks.cmd test
```

Без пути inspect/cache-import используют обезличенную фикстуру; это демонстрация,
а не новое измерение. Свой отчёт: `Tasks.cmd cache-import -InputFile 'C:\reports\controller.txt'`.
С installed Rust и GNU Make на Windows/Ubuntu:

```sh
make help
make build
make test
make inspect INPUT=tests/fixtures/controller-empty.txt
make cache-import INPUT=tests/fixtures/controller-empty.txt
make cache-show
```

Cargo запускается offline/frozen, toolchain должен быть установлен заранее.
Makefile не ставит Make/Rust/драйверы и не загружает зависимости. Rust CLI
собран/запущен на Windows, прошли 10 тестов и проверка cache round-trip.
Ubuntu сборка и выполнение через GNU Make ещё не проверены.

В окне нажмите «Прочитать состояние». Используется официальный самостоятельный
ARCCONF 3.07.23980. Контроллер 1, команда GETCONFIG, только чтение. Никакие
драйверы, службы или параметры RAID при запуске проекта не меняются.

<a id="readme-detail-02"></a>

## Структура

- `src/RaidPanel.cs` — действующий Windows GUI; `src/lib.rs`, `src/main.rs` — Rust parser/CLI/cache.
- `scripts/` — сборка и запуск; Open-Portable-Panel.cmd относится к структуре USB-комплекта.
- `vendor/arcconf/` — локальная копия официального ARCCONF с DLL и лицензией.
- `tests/fixtures/` — обезличенный реальный ответ контроллера.
- `bin/` — собираемый EXE и проверочное изображение, не исходники.
- `docs/` — история решений, диагностика и ограничения.

<a id="readme-detail-03"></a>

## Что уже работает

Вкладка «Датчики / защита кэша»: раздельно температура контроллера и AFM/supercap,
порог только для источника, который его сообщил, состояние, заряд, ресурс и
напряжение модуля. JSON Rust включает sensors/backup_unit. Описание платы и
фотографий: [docs/HARDWARE-AND-SENSORS.md](docs/HARDWARE-AND-SENSORS.md).

Чтение состояния, температуры, режима, прошивки и лимита PHY; таблица реальных
линий CN0–CN3, lane, Channel ID, Device ID, PHY; полный ответ контроллера.
Один экземпляр панели, без автоопроса; повторное чтение в экземпляре не чаще
раза в 15 минут. Параллельные внешние ARCCONF-запросы это не блокирует.

<a id="readme-detail-04"></a>

## Ограничения

Это начальная панель мониторинга и отдельная симуляция, не полная замена maxView.
Создание/удаление реальных массивов, управление кэшем, тесты накопителей и прошивка не реализованы.
Физические диски пока не подключены: их реальные сценарии не проверены.
Сборка unsigned, подпись vendor CLI проверяется при запуске. Ubuntu UI нет.
Виртуальные диски не эмулируют физические порты Adaptec: отдельный проект
`02-server\vm-lab` служит для VM/DSM/Ubuntu.

Состояние и следующие шаги: [docs/STATUS.md](docs/STATUS.md).
Даты и изменения: [docs/HISTORY.md](docs/HISTORY.md).

<a id="readme-detail-05"></a>

## Лицензия и авторство

Собственный код проекта — [MIT](LICENSE), Copyright (c) 2026 **d9911**
([профиль автора](https://github.com/d9911)). При распространении копий или
существенных частей кода, включая бинарные поставки, нужно сохранять уведомление
об авторских правах и текст лицензии. MIT допускает коммерческое использование
и закрытые производные; отдельная надпись об авторе в интерфейсе не обязательна.

ARCCONF, maxView, драйверы и DLL производителя под MIT не переводятся:
[сторонние компоненты](THIRD-PARTY-NOTICES.md). Сборка Windows копирует LICENSE
и THIRD-PARTY-NOTICES.md рядом с EXE. Публикация на GitHub не выполнялась.

<a id="readme-detail-06"></a>

## Простой запуск по системам

Windows: `Start.bat`. macOS: `sh Start.command`. Ubuntu: `sh start.sh`. Режимы, требования и исключения: [инструкция](docs/PORTABLE-START.md).

<a id="readme-author"></a>

## Автор

[d9911](https://github.com/d9911) · [d9911.org](https://d9911.org).

<a id="readme-license"></a>

## Лицензия

Собственный код проекта: **[MIT](LICENSE)**. Полные условия — в файле лицензии.

Сторонние инструменты, драйверы и образы ОС сохраняют собственные лицензии.
