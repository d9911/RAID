<div align="center">

# RAID Panel

**Sehen Sie, was Ihr Adaptec-Controller meldet. Üben Sie RAID, ohne eine Platte zu riskieren.**

Ein schreibgeschütztes Windows-Panel, ein Simulator für 16 Platten und ein Offline-Kommandozeilenwerkzeug.

[English](../README.md) · [Русский](README.ru.md) · [Español](README.es.md) · [Português](README.pt.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [中文](README.zh.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [Українська](README.uk.md)

[![License MIT](https://img.shields.io/badge/License-MIT-22A669)](../LICENSE)
![Rust](https://img.shields.io/badge/Rust-000000?logo=rust&logoColor=white) ![C#](https://img.shields.io/badge/C%23-512BD4?logo=dotnet&logoColor=white) ![WinForms](https://img.shields.io/badge/WinForms-0078D4)

</div>

| Simulator: ein Spiegel mit einer ausgefallenen Platte | Panel: Temperaturen und Cache-Schutz |
| --- | --- |
| ![RAID-Simulator](images/simulator.png) | ![Diagnose-Panel](images/panel.png) |

Die Fenster sind vorerst auf Russisch. Das Panel zeigt einen gespeicherten Bericht, keine Live-Messung.

## Was enthalten ist

| 🧪 Simulator | 🩺 Panel | ⌨️ raidctl |
| --- | --- | --- |
| Arrays aus 16 virtuellen Platten bauen, ausfallen lassen und wiederherstellen. Alles liegt im Speicher. | Liest Status, Temperatur, Firmware und 16 Lanes eines Adaptec-Controllers. Ändert nichts. | Wandelt einen gespeicherten Controller-Bericht in JSON um und behält Schnappschüsse. Arbeitet offline. |

## Den Simulator ausprobieren

Unter Windows doppelklicken Sie **`commands/windows/Simulator.cmd`**. Kein Controller, keine Administratorrechte, keine Downloads: Er baut mit dem .NET Framework, das Windows mitbringt.

1. Platten ankreuzen und eine RAID-Stufe wählen.
2. Den Plan berechnen: Kapazität und erlaubte Ausfälle.
3. Das Array erstellen, dann per Rechtsklick eine Platte ausfallen lassen oder ersetzen.

| RAID | Platten | Erlaubte Ausfälle | Nutzbare Platten |
| --- | --- | --- | --- |
| 0 | ab 1 | 0 | N |
| 1 | 2 | 1 | 1 |
| 5 | ab 3 | 1 | N − 1 |
| 6 | ab 4 | 2 | N − 2 |
| 10 | ab 4, gerade | eine je Paar | N / 2 |
| 50 | 2+ × 3+ | eine je Gruppe | N − Gruppen |
| 60 | 2+ × 4+ | zwei je Gruppe | N − 2 × Gruppen |

Die Regeln im Detail (auf Russisch): [Simulationsleitfaden](SIMULATION.md).

## Befehle

Alles Startbare liegt im Ordner [commands](../commands), nach System sortiert.

| Windows: Doppelklick | Was es tut |
| --- | --- |
| `Simulator.cmd` | RAID-Simulator, sicher für jeden Computer |
| `Panel.cmd` | liest einen echten Adaptec-Controller |
| `Raidctl.cmd` | wandelt einen gespeicherten Bericht in JSON um |
| `maxView-password.cmd` | legt das Konto `maxview` an oder setzt ein neues Passwort |
| `maxView-open.cmd` | öffnet die maxView-Anmeldeseite |
| `Build-and-check.cmd` | baut die App und prüft sie |

| System | Berichtswerkzeug | Tests |
| --- | --- | --- |
| macOS | `sh commands/macos/raidctl.command` | `sh commands/macos/test.command` |
| Ubuntu und andere Linux | `sh commands/linux/raidctl.sh` | `sh commands/linux/test.sh` |

Die Fenster von Simulator und Panel laufen nur unter Windows.

## raidctl

![raidctl liest einen gespeicherten Controller-Bericht](demo.gif)

Sie brauchen [Rust](https://www.rust-lang.org/tools/install). Es gibt keine weiteren Abhängigkeiten. Ohne Argumente zeigt das Werkzeug den Beispielbericht; um Ihren eigenen zu lesen:

```sh
sh commands/linux/raidctl.sh inspect report.txt
```

Unter Windows: `commands\windows\Raidctl.cmd inspect C:\reports\report.txt`.

| Befehl | Was er tut |
| --- | --- |
| `inspect FILE` | gibt einen gespeicherten `GETCONFIG`-Bericht als JSON aus |
| `cache-import FILE` | speichert den Bericht ohne Seriennummern |
| `cache-show` | zeigt den letzten Schnappschuss und sein Alter |
| `doctor` | listet auf, was dieser Build kann |

## Panel für einen echten Controller

1. Besorgen Sie das offizielle **ARCCONF 3.07.23980** von Microchip und legen Sie es in `app/windows/vendor/arcconf` ([Anleitung](../app/windows/vendor/README.md)).
2. Doppelklicken Sie `commands/windows/Panel.cmd` und erlauben Sie Administratorrechte.
3. Drücken Sie **«Прочитать состояние»** (Status lesen).

Das Panel liest nur, fragt nie von selbst ab und wiederholt eine Messung höchstens einmal in 15 Minuten. Es prüft beim Start die Signatur von ARCCONF.

## Das maxView-Passwort zurücksetzen

Der **maxView Storage Manager** ist das herstellereigene Programm für Adaptec-Controller. Er öffnet im Browser unter `https://127.0.0.1:8443` und verlangt eine Anmeldung. Diese Anmeldung ist **ein Windows-Konto**, kein Passwort des Controllers, des Arrays oder der Platten. Ein vergessenes Passwort wird daher in Windows geändert, das alte wird nicht gebraucht.

`maxView-password.cmd` erledigt das für ein eigenes Konto namens `maxview`:

1. Doppelklicken Sie `commands/windows/maxView-password.cmd` und erlauben Sie Administratorrechte.
2. Geben Sie ein neues Passwort zweimal ein und drücken Sie **Change password and save**. Gibt es das Konto noch nicht, heißt die Schaltfläche **Create maxview admin**.
3. Die maxView-Seite öffnet sich. Melden Sie sich als `maxview` mit dem neuen Passwort an.

```mermaid
flowchart LR
  A[maxView-password.cmd] --> B[Windows-Konto maxview]
  A --> C[.env auf diesem Computer]
  B --> D[Bei maxView anmelden]
```

- **Das Konto ist Administrator des gesamten Computers.** Wählen Sie ein starkes Passwort. Brauchen Sie es nicht mehr, führen Sie `net user maxview /delete` als Administrator aus.
- Ihr eigenes Windows-Konto, die Arrays, die Platten und die Treiber werden nicht verändert. Heißt bereits ein anderes Konto `maxview`, hält das Werkzeug an.
- Das Passwort wird in `.env` im Projektordner als Klartext gespeichert. Nur Sie, das System und Administratoren können die Datei öffnen, und Git ignoriert sie.
- Wieder vergessen? Sehen Sie in `.env` auf `MAXVIEW_PASSWORD`, oder führen Sie das Werkzeug erneut aus.
- Immer noch keine Anmeldung möglich? Prüfen Sie, ob der maxView-Webserver und der Redfish-Server in den Windows-Diensten laufen. Ein neues Passwort startet sie nicht.

Simulator, Panel und raidctl brauchen dieses Passwort nicht.

## Technologie-Stack

| Teil | Technologien |
| --- | --- |
| **Windows-App** | ![C#](https://img.shields.io/badge/C%23-512BD4?logo=dotnet&logoColor=white) ![.NET Framework](https://img.shields.io/badge/.NET%20Framework-512BD4?logo=dotnet&logoColor=white) ![WinForms](https://img.shields.io/badge/WinForms-0078D4) |
| **raidctl** | ![Rust](https://img.shields.io/badge/Rust-000000?logo=rust&logoColor=white) |
| **Werkzeuge** | ![PowerShell](https://img.shields.io/badge/PowerShell-5391FE) ![Make](https://img.shields.io/badge/Make-6D00CC?logo=gnu&logoColor=white) ![Adaptec ARCCONF](https://img.shields.io/badge/Adaptec%20ARCCONF-5A6472) |
| **Qualität** | ![cargo test](https://img.shields.io/badge/cargo%20test-000000?logo=rust&logoColor=white) |

## Struktur

```text
commands/          was man startet: windows, macos, linux
app/
  windows/         Panel und Simulator (C#), PowerShell-Skripte
    vendor/        Platz für ARCCONF, nicht enthalten
  raidctl/         Berichtswerkzeug (Rust): Cargo.toml, src, tests
  assets/          Icon und Titelbild
docs/              Übersetzungen, Bilder, Leitfäden
```

## Grenzen

- Geprüft mit einem Controller, einem ASR81605ZQ ohne Platten. Berichte mit echten Platten wurden nicht getestet.
- Erstellt oder löscht keine echten Arrays, ändert den Cache nicht und aktualisiert keine Firmware.
- Der Simulator modelliert Kapazität und Ausfälle, nicht Geschwindigkeit oder Wiederaufbauzeit.

**Als Nächstes:** eine gemeinsame App für Windows und Linux, eine Karte der physischen Platten, englische Fenster.

## Autor und Lizenz

Denis Gutsuliak ([d9911.org](https://d9911.org/)), 2026. Code und Grafik: [MIT](../LICENSE). ARCCONF, maxView, Treiber und Firmware gehören ihrem Hersteller und sind nicht enthalten: [Hinweise zu Drittanbietern](THIRD-PARTY-NOTICES.md). Dieses Projekt steht in keiner Verbindung zu Microchip oder Adaptec.
