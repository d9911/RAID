<div align="center">
  <img src="../app/assets/icon.svg" width="104" height="104" alt="RAID Panel">

  # RAID Panel

  **Mira lo que informa tu controladora Adaptec. Practica RAID sin arriesgar discos.**

  Un panel de Windows de solo lectura, un simulador de 16 discos y una herramienta de consola.

  [English](../README.md) · [Русский](README.ru.md) · [Español](README.es.md) · [Português](README.pt.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [中文](README.zh.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [Українська](README.uk.md)

  [![Probar el simulador](https://img.shields.io/badge/Probar%20el%20simulador-Simulator.cmd-6fd9c4?style=for-the-badge&labelColor=171923)](#prueba-el-simulador)
  [![License MIT](https://img.shields.io/badge/License-MIT-22A669)](../LICENSE)

  ![Rust](https://img.shields.io/badge/Rust-000000?logo=rust&logoColor=white) ![C#](https://img.shields.io/badge/C%23-512BD4?logo=dotnet&logoColor=white) ![WinForms](https://img.shields.io/badge/WinForms-0078D4)

</div>

| Simulador: un espejo con un disco averiado | Panel: temperaturas y protección de caché |
| --- | --- |
| ![Simulador RAID](images/simulator.png) | ![Panel de diagnóstico](images/panel.png) |

<sub>Por ahora las ventanas están en ruso. El panel muestra un informe guardado, no una lectura en vivo.</sub>

## Qué incluye

| 🧪 Simulador | 🩺 Panel | ⌨️ raidctl |
| --- | --- | --- |
| Crea conjuntos con 16 discos virtuales, provoca fallos y recupéralos. Todo vive en memoria. | Lee el estado, la temperatura, el firmware y 16 líneas de una controladora Adaptec. No cambia nada. | Convierte un informe guardado en JSON y conserva copias. Funciona sin conexión. |

## Prueba el simulador

En Windows, haz doble clic en **`commands/windows/Simulator.cmd`**. Sin controladora, sin permisos de administrador y sin descargas: se compila con el .NET Framework incluido en Windows.

1. Marca los discos y elige un nivel RAID.
2. Calcula el plan: capacidad y fallos permitidos.
3. Crea el conjunto y usa el botón derecho sobre un disco para averiarlo o reemplazarlo.

| RAID | Discos | Fallos permitidos | Discos útiles |
| --- | --- | --- | --- |
| 0 | desde 1 | 0 | N |
| 1 | 2 | 1 | 1 |
| 5 | desde 3 | 1 | N − 1 |
| 6 | desde 4 | 2 | N − 2 |
| 10 | desde 4, número par | uno por pareja | N / 2 |
| 50 | 2+ × 3+ | uno por grupo | N − grupos |
| 60 | 2+ × 4+ | dos por grupo | N − 2 × grupos |

Todas las reglas (en ruso): [guía del simulador](SIMULATION.md).

## Comandos

Todo lo que se puede ejecutar está en la carpeta [commands](../commands), ordenado por sistema.

| Windows: doble clic | Qué hace |
| --- | --- |
| `Simulator.cmd` | simulador RAID, seguro en cualquier ordenador |
| `Panel.cmd` | lee una controladora Adaptec real |
| `Raidctl.cmd` | convierte un informe guardado en JSON |
| `maxView-password.cmd` | crea la cuenta `maxview` o le pone una contraseña nueva |
| `maxView-open.cmd` | abre la página de acceso de maxView |
| `Build-and-check.cmd` | compila la aplicación y la comprueba |

| Sistema | Lector de informes | Pruebas |
| --- | --- | --- |
| macOS | `sh commands/macos/raidctl.command` | `sh commands/macos/test.command` |
| Ubuntu y otros Linux | `sh commands/linux/raidctl.sh` | `sh commands/linux/test.sh` |

Las ventanas del simulador y del panel solo funcionan en Windows.

## raidctl

![raidctl lee un informe guardado](demo.gif)

Necesitas [Rust](https://www.rust-lang.org/tools/install). No hay más dependencias. Sin argumentos, la herramienta muestra el informe de ejemplo; para leer el tuyo:

```sh
sh commands/linux/raidctl.sh inspect report.txt
```

En Windows: `commands\windows\Raidctl.cmd inspect C:\reports\report.txt`.

| Comando | Qué hace |
| --- | --- |
| `inspect ARCHIVO` | imprime en JSON un informe `GETCONFIG` guardado |
| `cache-import ARCHIVO` | guarda el informe sin números de serie |
| `cache-show` | muestra la última copia y su antigüedad |
| `doctor` | enumera lo que puede hacer esta versión |

## Panel para una controladora real

1. Consigue el **ARCCONF 3.07.23980** oficial de Microchip y ponlo en `app/windows/vendor/arcconf` ([instrucciones](../app/windows/vendor/README.md)).
2. Haz doble clic en `commands/windows/Panel.cmd` y acepta los permisos de administrador.
3. Pulsa **«Прочитать состояние»** (Leer estado).

El panel solo lee, nunca consulta por su cuenta y repite una lectura como mucho cada 15 minutos. Al arrancar comprueba la firma de ARCCONF.

## Restablecer la contraseña de maxView

**maxView Storage Manager** es el programa del propio fabricante para las controladoras Adaptec. Se abre en el navegador en `https://127.0.0.1:8443` y pide iniciar sesión. Ese acceso es **una cuenta de Windows**, no una contraseña de la controladora, del conjunto ni de los discos. Por eso una contraseña olvidada se cambia en Windows y no hace falta la anterior.

`maxView-password.cmd` lo hace para una cuenta separada llamada `maxview`:

1. Haz doble clic en `commands/windows/maxView-password.cmd` y acepta los permisos de administrador.
2. Escribe la contraseña nueva dos veces y pulsa **Change password and save**. Si la cuenta aún no existe, el botón dice **Create maxview admin**.
3. Se abre la página de maxView. Entra como `maxview` con la contraseña nueva.

```mermaid
flowchart LR
  A[maxView-password.cmd] --> B[Cuenta de Windows maxview]
  A --> C[Archivo .env en este ordenador]
  B --> D[Acceso a maxView]
```

- **Esa cuenta administra todo el ordenador.** Elige una contraseña segura. Si ya no la necesitas, ejecuta `net user maxview /delete` como administrador.
- Tu cuenta de Windows, los conjuntos, los discos y los controladores no cambian. Si otra cuenta ya se llama `maxview`, la herramienta se detiene.
- La contraseña se guarda en `.env`, en la carpeta del proyecto, como texto sin cifrar. Solo tú, el sistema y los administradores podéis abrirlo, y Git lo ignora.
- ¿La olvidaste otra vez? Mira `MAXVIEW_PASSWORD` en `.env` o ejecuta la herramienta de nuevo.
- ¿Sigues sin poder entrar? Comprueba en los Servicios de Windows que funcionan el servidor web de maxView y Redfish Server. Una contraseña nueva no los arranca.

El simulador, el panel y raidctl no necesitan esta contraseña.

## Tecnologías

| Parte | Tecnologías |
| --- | --- |
| **Aplicación de Windows** | ![C#](https://img.shields.io/badge/C%23-512BD4?logo=dotnet&logoColor=white) ![.NET Framework](https://img.shields.io/badge/.NET%20Framework-512BD4?logo=dotnet&logoColor=white) ![WinForms](https://img.shields.io/badge/WinForms-0078D4) |
| **raidctl** | ![Rust](https://img.shields.io/badge/Rust-000000?logo=rust&logoColor=white) |
| **Herramientas** | ![PowerShell](https://img.shields.io/badge/PowerShell-5391FE) ![Make](https://img.shields.io/badge/Make-6D00CC?logo=gnu&logoColor=white) ![Adaptec ARCCONF](https://img.shields.io/badge/Adaptec%20ARCCONF-5A6472) |
| **Calidad** | ![cargo test](https://img.shields.io/badge/cargo%20test-000000?logo=rust&logoColor=white) |

## Estructura

```text
commands/          lo que se ejecuta: windows, macos, linux
app/
  windows/         panel y simulador (C#), scripts de PowerShell
    vendor/        sitio para ARCCONF, no incluido
  raidctl/         lector de informes (Rust): Cargo.toml, src, tests
  assets/          icono y portada
docs/              traducciones, imágenes, guías
```

## Límites

- Comprobado con una sola controladora, una ASR81605ZQ sin discos. No se han probado informes con discos reales.
- No crea ni elimina conjuntos reales, no cambia la caché ni actualiza el firmware.
- El simulador calcula capacidad y fallos, no velocidad ni tiempo de reconstrucción.

**Próximos pasos:** una sola aplicación para Windows y Linux, un mapa de discos físicos y ventanas en inglés.

## Autor y licencia

Denis Gutsuliak ([d9911.org](https://d9911.org/)), 2026. Código e ilustraciones: [MIT](../LICENSE). ARCCONF, maxView, los controladores y el firmware pertenecen a su fabricante y no se incluyen: [avisos de terceros](THIRD-PARTY-NOTICES.md). Este proyecto no está vinculado a Microchip ni a Adaptec.
