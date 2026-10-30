# RAID Panel

<img src="assets/icon.svg" alt="RAID Panel icon" width="112">

[English](README.en.md) · [Русский](README.md) · [Español](README.es.md)

![Rust 2021](https://img.shields.io/badge/Rust-2021-000000?logo=rust&logoColor=white)
![UI C# / WinForms](https://img.shields.io/badge/UI-C%23%20%2F%20WinForms-512BD4?logo=dotnet&logoColor=white)
![CLI Offline reports](https://img.shields.io/badge/CLI-Offline%20reports-4472C4)
[![License MIT](https://img.shields.io/badge/License-MIT-22A669)](LICENSE)

Diagnóstico de solo lectura y simulador RAID independiente.

<details>
<summary>Contenido</summary>

[Funciones](#readme-features) · [Tecnologías](#readme-stack) · [Inicio rápido](#readme-start) · [Diagnóstico del hardware de solo lectura](#readme-detail-01) · [Simulación independiente](#readme-detail-02) · [Núcleo Rust y plan](#readme-detail-03) · [Herramientas opcionales maxView](#readme-detail-04) · [Estructura y límites](#readme-detail-05) · [Licencia y distribución](#readme-detail-06) · [Inicio por sistema](#readme-detail-07) · [Autor](#readme-author) · [Licencia](#readme-license)

</details>

<a id="readme-preview"></a>

![RAID — Vista previa](docs/images/preview.png)

Ventana real del simulador WinForms con datos de prueba. No utiliza discos físicos ni la controladora.

<a id="readme-features"></a>

## Funciones

| Función | Comportamiento |
| --- | --- |
| Diagnóstico | Panel Windows lee ARCCONF; sin sondeo automático |
| Simulación | Modelo separado de discos virtuales en memoria |
| CLI sin conexión | Rust analiza informes guardados |

<a id="readme-stack"></a>

## Tecnologías

| Componente | Implementación | Fuente |
| --- | --- | --- |
| Interfaz | C# / .NET Framework / WinForms | [RaidPanel.cs](src/RaidPanel.cs) |
| Núcleo | Rust 2021; CLI raidctl sin conexión; sin crates externos | [Cargo.toml](Cargo.toml) |
| Simulación | Discos virtuales en memoria; sin escritura física | [RaidPanel.cs](src/RaidPanel.cs) |
| Herramientas | PowerShell / Adaptec ARCCONF | [Build.ps1](scripts/Build.ps1) |

<a id="readme-start"></a>

## Inicio rápido

| Sistema | Inicio |
| --- | --- |
| Windows | `Start.bat` |
| macOS | `sh Start.command` |
| Ubuntu | `sh start.sh` |

Lee los [modos y requisitos](docs/PORTABLE-START.md) antes de iniciar. El arranque nativo en macOS sigue sin verificarse.

Windows abre el simulador; POSIX ejecuta la CLI Rust con un informe de prueba. No es una nueva comprobación del hardware.

Aplicación Windows en C#, .NET Framework y WinForms, con un núcleo inicial de informes en Rust. **Start.cmd** compila cuando hace falta y abre el panel mediante UAC. **Build.cmd** compila y verifica el análisis de una muestra guardada, el modelo de simulación y el renderizado de ambas ventanas sin consultar el controlador. El panel no necesita cuenta maxView, servidor ni puerto abierto. La interfaz actual está en ruso.

<a id="readme-detail-01"></a>

## Diagnóstico del hardware de solo lectura

Pulse **«Прочитать состояние»** (Leer estado) para consultar manualmente GETCONFIG del controlador 1 con el ARCCONF oficial independiente **3.07.23980** probado. No lo sustituya por el CLI incluido en maxView. El panel no cambia controladores de Windows, servicios, firmware ni parámetros RAID.

Muestra estado, temperatura, modo, firmware y límite PHY; las filas de conexiones CN0–CN3 incluyen lane, Channel ID, Device ID y PHY, además de la respuesta completa. La pestaña de sensores/protección de caché separa temperaturas del controlador y AFM/supercondensador; cada umbral corresponde únicamente a su fuente. Estado, carga, salud y voltaje aparecen cuando se informan. El JSON Rust incluye sensors/backup_unit. Véase [hardware y sensores](docs/HARDWARE-AND-SENSORS.md).

Una instancia del panel, sin sondeo automático. Las lecturas repetidas dentro de esa instancia se limitan a una cada 15 minutos. Esto no bloquea consultas ARCCONF independientes de otras aplicaciones.

<a id="readme-detail-02"></a>

## Simulación independiente

**Simulate.cmd** abre un simulador sin UAC, ARCCONF ni discos físicos. Sus 16 discos en memoria permiten planificar RAID 0/1/5/6/10/50/60, crear matrices virtuales, simular fallos y recuperar. Seleccione discos, ajuste tamaños libres, elija nivel/nombre y grupos para RAID50/60, calcule un plan y confirme su creación en simulación. El menú contextual de un disco asignado permite fallo o sustitución/recuperación. Cerrar la ventana borra todo el estado simulado.

Es un modelo de configuración y fallos, no un dispositivo de bloques: no crea archivos, particiones, imágenes ni carpetas compartidas y no modifica hardware. La reconstrucción es instantánea; no modela duración ni rendimiento. No demuestra operaciones sobre matrices físicas. [Guía de simulación](docs/SIMULATION.md).

<a id="readme-detail-03"></a>

## Núcleo Rust y plan

El [plan](docs/PLAN.md) incluye Windows/Ubuntu, caché, administración de matrices, SMB/Samba y Proxmox: son áreas previstas, no funciones terminadas. [Investigación y licencias](docs/RESEARCH.md).

**raidctl**, sin crates externos, analiza informes GETCONFIG guardados sin red ni cambios RAID. Su caché de monitorización en `data/cache` no es la caché write-back del controlador. Las importaciones tienen `live=false`, fecha de medición desconocida y antigüedad desde la importación.

Windows sin Make:

```powershell
.\Tasks.cmd doctor
.\Tasks.cmd inspect
.\Tasks.cmd cache-import
.\Tasks.cmd cache-show
.\Tasks.cmd test
```

Sin ruta, inspect/cache-import usan una muestra anonimizada: demostración, no medición reciente. Informe propio:

```powershell
.\Tasks.cmd cache-import -InputFile 'C:\reports\controller.txt'
```

Con Rust y GNU Make instalados (flujo previsto Windows/Ubuntu):

```sh
make help
make build
make test
make inspect INPUT=tests/fixtures/controller-empty.txt
make cache-import INPUT=tests/fixtures/controller-empty.txt
make cache-show
```

Cargo usa offline/frozen; el toolchain debe estar instalado. Makefile no instala Make, Rust ni drivers y no descarga dependencias. Se comprobaron compilación/ejecución del CLI Rust en Windows, 10 pruebas y escritura/lectura de caché. La compilación Ubuntu y ejecución mediante GNU Make aún no están verificadas. No hay interfaz Ubuntu.

<a id="readme-detail-04"></a>

## Herramientas opcionales maxView

**Configure-MaxView-Account.cmd** abre la creación explícita del administrador local Windows `maxview`, con dos campos de contraseña enmascarados y UAC. Tiene privilegios administrativos de todo Windows. No cambia tu cuenta principal ni guarda contraseñas en el proyecto. Permite restablecer, con confirmación, la contraseña de una cuenta creada previamente por esta herramienta. **Open-MaxView.cmd** abre el acceso del maxView instalado. Estas herramientas son independientes del diagnóstico: utilizar el panel no requiere crear una cuenta.

<a id="readme-detail-05"></a>

## Estructura y límites

- `src/RaidPanel.cs`: GUI Windows; `src/lib.rs`, `src/main.rs`: parser/CLI/caché Rust.
- `scripts/`: compilación e inicio; Open-Portable-Panel.cmd pertenece a otra estructura de kit USB.
- `vendor/arcconf/`: copia local ignorada del CLI oficial, DLL y licencia; obténgalos por separado.
- `tests/fixtures/`: respuesta guardada y anonimizada del controlador.
- `bin/`: EXE e imágenes generados; `assets/`: ilustraciones originales y generador ICO.
- `docs/`: decisiones, diagnóstico y límites.

Es un panel inicial de monitorización y un simulador separado, no un sustituto completo de maxView. No implementa creación/eliminación real de matrices, administración de caché, pruebas de discos ni firmware. No había discos físicos conectados en las verificaciones documentadas; los escenarios con discos y matrices reales siguen sin comprobar. La compilación no está firmada; se verifica la firma del CLI del fabricante al iniciar. Los discos virtuales no emulan puertos Adaptec físicos. VM/DSM/Ubuntu pertenecen al proyecto vm-lab independiente.

[Estado](docs/STATUS.md) · [Historial](docs/HISTORY.md). La integración del icono se comprobó con compilación y renderizado Windows sobre muestras, sin nueva medición del hardware.

<a id="readme-detail-06"></a>

## Licencia y distribución

Código, ilustraciones y documentación originales: [MIT](LICENSE), Copyright (c) 2026 **[d9911](https://github.com/d9911)**. Conserve el aviso y licencia al distribuir copias sustanciales o binarios. Se permite uso comercial y derivados cerrados.

**ARCCONF, DLL del fabricante, maxView, drivers y firmware no son MIT; esta licencia no autoriza incluirlos en una distribución.** Obténgalos por separado bajo sus condiciones; [avisos de terceros](THIRD-PARTY-NOTICES.md). La compilación Windows copia LICENSE y THIRD-PARTY-NOTICES.md junto al EXE. No se afirma publicación en GitHub.

<a id="readme-detail-07"></a>

## Inicio por sistema

Windows: `Start.bat`. macOS: `sh Start.command`. Ubuntu: `sh start.sh`. Modos, requisitos y límites: [guía](docs/PORTABLE-START.md).

<a id="readme-author"></a>

## Autor

[d9911](https://github.com/d9911) · [d9911.org](https://d9911.org).

<a id="readme-license"></a>

## Licencia

Código original del proyecto: **[MIT](LICENSE)**. Consulta las condiciones completas en el archivo de licencia.

Las herramientas, controladores e imágenes de sistemas de terceros mantienen sus propias licencias.
