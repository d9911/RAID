<div align="center">

# RAID Panel

**Voyez ce que rapporte votre contrôleur Adaptec. Entraînez-vous au RAID sans risquer un disque.**

Un panneau Windows en lecture seule, un simulateur de 16 disques et un outil en ligne de commande hors ligne.

[English](../README.md) · [Русский](README.ru.md) · [Español](README.es.md) · [Português](README.pt.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [中文](README.zh.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [Українська](README.uk.md)

[![License MIT](https://img.shields.io/badge/License-MIT-22A669)](../LICENSE)
![Rust](https://img.shields.io/badge/Rust-000000?logo=rust&logoColor=white) ![C#](https://img.shields.io/badge/C%23-512BD4?logo=dotnet&logoColor=white) ![WinForms](https://img.shields.io/badge/WinForms-0078D4)

</div>

| Simulateur : un miroir avec un disque en panne | Panneau : températures et protection du cache |
| --- | --- |
| ![Simulateur RAID](images/simulator.png) | ![Panneau de diagnostic](images/panel.png) |

Les fenêtres sont en russe pour l'instant. Le panneau affiche un rapport enregistré, pas une lecture en direct.

## Ce qu'il contient

| 🧪 Simulateur | 🩺 Panneau | ⌨️ raidctl |
| --- | --- | --- |
| Construisez des grappes à partir de 16 disques virtuels, cassez-les et réparez-les. Tout vit en mémoire. | Lit l'état, la température, le firmware et 16 voies d'un contrôleur Adaptec. Ne change rien. | Convertit un rapport de contrôleur enregistré en JSON et conserve des instantanés. Fonctionne hors ligne. |

## Essayer le simulateur

Sous Windows, double-cliquez sur **`commands/windows/Simulator.cmd`**. Pas de contrôleur, pas de droits d'administrateur, pas de téléchargement : il se compile avec le .NET Framework fourni par Windows.

1. Cochez les disques et choisissez un niveau RAID.
2. Calculez le plan : capacité et pannes autorisées.
3. Créez la grappe, puis d'un clic droit sur un disque faites-le tomber en panne ou remplacez-le.

| RAID | Disques | Pannes autorisées | Disques utiles |
| --- | --- | --- | --- |
| 0 | à partir de 1 | 0 | N |
| 1 | 2 | 1 | 1 |
| 5 | à partir de 3 | 1 | N − 1 |
| 6 | à partir de 4 | 2 | N − 2 |
| 10 | à partir de 4, pair | une par paire | N / 2 |
| 50 | 2+ × 3+ | une par groupe | N − groupes |
| 60 | 2+ × 4+ | deux par groupe | N − 2 × groupes |

Les règles en détail (en russe) : [guide de simulation](SIMULATION.md).

## Commandes

Tout ce qui se lance est dans le dossier [commands](../commands), trié par système.

| Windows : double-clic | Ce que ça fait |
| --- | --- |
| `Simulator.cmd` | simulateur RAID, sans risque pour tout ordinateur |
| `Panel.cmd` | lit un vrai contrôleur Adaptec |
| `Raidctl.cmd` | convertit un rapport enregistré en JSON |
| `maxView-password.cmd` | crée le compte `maxview` ou définit un nouveau mot de passe |
| `maxView-open.cmd` | ouvre la page de connexion maxView |
| `Build-and-check.cmd` | compile l'application et la vérifie |

| Système | Outil de rapport | Tests |
| --- | --- | --- |
| macOS | `sh commands/macos/raidctl.command` | `sh commands/macos/test.command` |
| Ubuntu et autres Linux | `sh commands/linux/raidctl.sh` | `sh commands/linux/test.sh` |

Les fenêtres du simulateur et du panneau ne fonctionnent que sous Windows.

## raidctl

![raidctl lit un rapport de contrôleur enregistré](demo.gif)

Il vous faut [Rust](https://www.rust-lang.org/tools/install). Aucune autre dépendance. Sans argument, l'outil affiche le rapport d'exemple ; pour lire le vôtre :

```sh
sh commands/linux/raidctl.sh inspect report.txt
```

Sous Windows : `commands\windows\Raidctl.cmd inspect C:\reports\report.txt`.

| Commande | Ce qu'elle fait |
| --- | --- |
| `inspect FILE` | affiche un rapport `GETCONFIG` enregistré en JSON |
| `cache-import FILE` | enregistre le rapport sans numéros de série |
| `cache-show` | montre le dernier instantané et son âge |
| `doctor` | liste ce que sait faire cette build |

## Panneau pour un vrai contrôleur

1. Procurez-vous l'**ARCCONF 3.07.23980** officiel de Microchip et placez-le dans `app/windows/vendor/arcconf` ([instructions](../app/windows/vendor/README.md)).
2. Double-cliquez sur `commands/windows/Panel.cmd` et autorisez les droits d'administrateur.
3. Appuyez sur **«Прочитать состояние»** (Lire l'état).

Le panneau ne fait que lire, ne sonde jamais de lui-même et ne répète une lecture qu'une fois toutes les 15 minutes au plus. Il vérifie la signature d'ARCCONF au démarrage.

## Réinitialiser le mot de passe maxView

**maxView Storage Manager** est le programme du fabricant pour les contrôleurs Adaptec. Il s'ouvre dans le navigateur à `https://127.0.0.1:8443` et demande une connexion. Cette connexion est **un compte Windows**, pas un mot de passe du contrôleur, de la grappe ou des disques. Un mot de passe oublié se change donc dans Windows, et l'ancien n'est pas nécessaire.

`maxView-password.cmd` le fait pour un compte distinct nommé `maxview` :

1. Double-cliquez sur `commands/windows/maxView-password.cmd` et autorisez les droits d'administrateur.
2. Saisissez un nouveau mot de passe deux fois et appuyez sur **Change password and save**. Si le compte n'existe pas encore, le bouton indique **Create maxview admin**.
3. La page maxView s'ouvre. Connectez-vous comme `maxview` avec le nouveau mot de passe.

```mermaid
flowchart LR
  A[maxView-password.cmd] --> B[Compte Windows maxview]
  A --> C[.env sur cet ordinateur]
  B --> D[Se connecter à maxView]
```

- **Le compte est administrateur de tout l'ordinateur.** Choisissez un mot de passe fort. Si vous n'en avez plus besoin, exécutez `net user maxview /delete` en administrateur.
- Votre propre compte Windows, les grappes, les disques et les pilotes ne sont pas modifiés. Si un autre compte s'appelle déjà `maxview`, l'outil s'arrête.
- Le mot de passe est enregistré dans `.env` du dossier projet, en texte clair. Seuls vous, le système et les administrateurs peuvent ouvrir le fichier, et Git l'ignore.
- Encore oublié ? Regardez `MAXVIEW_PASSWORD` dans `.env`, ou relancez l'outil.
- Toujours pas de connexion ? Vérifiez que le serveur web maxView et le serveur Redfish tournent dans les Services Windows. Un nouveau mot de passe ne les démarre pas.

Le simulateur, le panneau et raidctl n'ont pas besoin de ce mot de passe.

## Pile technologique

| Partie | Technologies |
| --- | --- |
| **Application Windows** | ![C#](https://img.shields.io/badge/C%23-512BD4?logo=dotnet&logoColor=white) ![.NET Framework](https://img.shields.io/badge/.NET%20Framework-512BD4?logo=dotnet&logoColor=white) ![WinForms](https://img.shields.io/badge/WinForms-0078D4) |
| **raidctl** | ![Rust](https://img.shields.io/badge/Rust-000000?logo=rust&logoColor=white) |
| **Outils** | ![PowerShell](https://img.shields.io/badge/PowerShell-5391FE) ![Make](https://img.shields.io/badge/Make-6D00CC?logo=gnu&logoColor=white) ![Adaptec ARCCONF](https://img.shields.io/badge/Adaptec%20ARCCONF-5A6472) |
| **Qualité** | ![cargo test](https://img.shields.io/badge/cargo%20test-000000?logo=rust&logoColor=white) |

## Structure

```text
commands/          ce que l'on lance : windows, macos, linux
app/
  windows/         panneau et simulateur (C#), scripts PowerShell
    vendor/        emplacement pour ARCCONF, non inclus
  raidctl/         outil de rapport (Rust) : Cargo.toml, src, tests
  assets/          icône et couverture
docs/              traductions, images, guides
```

## Limites

- Vérifié avec un contrôleur, un ASR81605ZQ sans disques. Les rapports avec de vrais disques n'ont pas été testés.
- Ne crée ni ne supprime de vraies grappes, ne change pas le cache et ne met pas à jour le firmware.
- Le simulateur modélise la capacité et les pannes, pas la vitesse ni le temps de reconstruction.

**Ensuite :** une application unique pour Windows et Linux, une carte des disques physiques, des fenêtres en anglais.

## Auteur et licence

Denis Gutsuliak ([d9911.org](https://d9911.org/)), 2026. Code et graphismes : [MIT](../LICENSE). ARCCONF, maxView, pilotes et firmware appartiennent à leur fabricant et ne sont pas inclus : [avis tiers](THIRD-PARTY-NOTICES.md). Ce projet n'est pas affilié à Microchip ni à Adaptec.
