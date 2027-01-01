<div align="center">

# RAID Panel

**Veja o que o seu controlador Adaptec informa. Pratique RAID sem arriscar um disco.**

Um painel somente-leitura para Windows, um simulador de 16 discos e uma ferramenta de linha de comando offline.

[English](../README.md) · [Русский](README.ru.md) · [Español](README.es.md) · [Português](README.pt.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [中文](README.zh.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [Українська](README.uk.md)

[![License MIT](https://img.shields.io/badge/License-MIT-22A669)](../LICENSE)
![Rust](https://img.shields.io/badge/Rust-000000?logo=rust&logoColor=white) ![C#](https://img.shields.io/badge/C%23-512BD4?logo=dotnet&logoColor=white) ![WinForms](https://img.shields.io/badge/WinForms-0078D4)

</div>

| Simulador: um espelho com um disco falho | Painel: temperaturas e proteção de cache |
| --- | --- |
| ![Simulador RAID](images/simulator.png) | ![Painel de diagnóstico](images/panel.png) |

As janelas estão em russo por enquanto. O painel mostra um relatório salvo, não uma leitura ao vivo.

## O que há dentro

| 🧪 Simulador | 🩺 Painel | ⌨️ raidctl |
| --- | --- | --- |
| Monte arranjos a partir de 16 discos virtuais, quebre-os e recupere-os. Tudo fica na memória. | Lê estado, temperatura, firmware e as 16 vias de um controlador Adaptec. Não altera nada. | Converte um relatório salvo do controlador em JSON e guarda instantâneos. Funciona offline. |

## Experimente o simulador

No Windows, dê dois cliques em **`commands/windows/Simulator.cmd`**. Sem controlador, sem direitos de administrador e sem downloads: ele compila com o .NET Framework que já vem no Windows.

1. Marque os discos e escolha um nível RAID.
2. Calcule o plano: capacidade e falhas permitidas.
3. Crie o arranjo e, com o botão direito num disco, provoque uma falha ou substitua-o.

| RAID | Discos | Falhas permitidas | Discos úteis |
| --- | --- | --- | --- |
| 0 | a partir de 1 | 0 | N |
| 1 | 2 | 1 | 1 |
| 5 | a partir de 3 | 1 | N − 1 |
| 6 | a partir de 4 | 2 | N − 2 |
| 10 | a partir de 4, par | uma por par | N / 2 |
| 50 | 2+ × 3+ | uma por grupo | N − grupos |
| 60 | 2+ × 4+ | duas por grupo | N − 2 × grupos |

As regras em detalhe (em russo): [guia de simulação](SIMULATION.md).

## Comandos

Tudo o que você pode iniciar está na pasta [commands](../commands), organizado por sistema.

| Windows: dois cliques | O que faz |
| --- | --- |
| `Simulator.cmd` | simulador RAID, seguro para qualquer computador |
| `Panel.cmd` | lê um controlador Adaptec real |
| `Raidctl.cmd` | converte um relatório salvo em JSON |
| `maxView-password.cmd` | cria a conta `maxview` ou define uma nova senha |
| `maxView-open.cmd` | abre a página de login do maxView |
| `Build-and-check.cmd` | compila o app e o verifica |

| Sistema | Ferramenta de relatório | Testes |
| --- | --- | --- |
| macOS | `sh commands/macos/raidctl.command` | `sh commands/macos/test.command` |
| Ubuntu e outros Linux | `sh commands/linux/raidctl.sh` | `sh commands/linux/test.sh` |

As janelas do simulador e do painel funcionam apenas no Windows.

## raidctl

![raidctl lê um relatório salvo do controlador](demo.gif)

Você precisa do [Rust](https://www.rust-lang.org/tools/install). Não há outras dependências. Sem argumentos, a ferramenta mostra o relatório de exemplo; para ler o seu:

```sh
sh commands/linux/raidctl.sh inspect report.txt
```

No Windows: `commands\windows\Raidctl.cmd inspect C:\reports\report.txt`.

| Comando | O que faz |
| --- | --- |
| `inspect FILE` | imprime um relatório `GETCONFIG` salvo como JSON |
| `cache-import FILE` | salva o relatório sem números de série |
| `cache-show` | mostra o último instantâneo e sua idade |
| `doctor` | lista o que esta build sabe fazer |

## Painel para um controlador real

1. Obtenha o **ARCCONF 3.07.23980** oficial da Microchip e coloque-o em `app/windows/vendor/arcconf` ([instruções](../app/windows/vendor/README.md)).
2. Dê dois cliques em `commands/windows/Panel.cmd` e permita direitos de administrador.
3. Pressione **«Прочитать состояние»** (Ler estado).

O painel apenas lê, nunca consulta por conta própria e repete uma leitura no máximo uma vez a cada 15 minutos. Ele verifica a assinatura do ARCCONF ao iniciar.

## Redefinir a senha do maxView

O **maxView Storage Manager** é o programa do próprio fornecedor para controladores Adaptec. Ele abre no navegador em `https://127.0.0.1:8443` e pede um login. Esse login é **uma conta do Windows**, não uma senha do controlador, do arranjo ou dos discos. Por isso uma senha esquecida se troca no Windows, e a antiga não é necessária.

`maxView-password.cmd` faz isso para uma conta separada chamada `maxview`:

1. Dê dois cliques em `commands/windows/maxView-password.cmd` e permita direitos de administrador.
2. Digite uma nova senha duas vezes e pressione **Change password and save**. Se a conta ainda não existir, o botão diz **Create maxview admin**.
3. A página do maxView abre. Entre como `maxview` com a nova senha.

```mermaid
flowchart LR
  A[maxView-password.cmd] --> B[Conta Windows maxview]
  A --> C[.env neste computador]
  B --> D[Entrar no maxView]
```

- **A conta é administradora de todo o computador.** Escolha uma senha forte. Se não precisar mais, rode `net user maxview /delete` como administrador.
- Sua própria conta do Windows, os arranjos, os discos e os drivers não são alterados. Se já existir outra conta chamada `maxview`, a ferramenta para.
- A senha é salva em `.env` na pasta do projeto, como texto simples. Só você, o sistema e administradores podem abrir o arquivo, e o Git o ignora.
- Esqueceu de novo? Veja `MAXVIEW_PASSWORD` em `.env`, ou rode a ferramenta mais uma vez.
- Ainda não consegue entrar? Verifique se o servidor web do maxView e o servidor Redfish estão rodando nos Serviços do Windows. Uma nova senha não os inicia.

O simulador, o painel e o raidctl não precisam dessa senha.

## Pilha tecnológica

| Parte | Tecnologias |
| --- | --- |
| **App Windows** | ![C#](https://img.shields.io/badge/C%23-512BD4?logo=dotnet&logoColor=white) ![.NET Framework](https://img.shields.io/badge/.NET%20Framework-512BD4?logo=dotnet&logoColor=white) ![WinForms](https://img.shields.io/badge/WinForms-0078D4) |
| **raidctl** | ![Rust](https://img.shields.io/badge/Rust-000000?logo=rust&logoColor=white) |
| **Ferramentas** | ![PowerShell](https://img.shields.io/badge/PowerShell-5391FE) ![Make](https://img.shields.io/badge/Make-6D00CC?logo=gnu&logoColor=white) ![Adaptec ARCCONF](https://img.shields.io/badge/Adaptec%20ARCCONF-5A6472) |
| **Qualidade** | ![cargo test](https://img.shields.io/badge/cargo%20test-000000?logo=rust&logoColor=white) |

## Estrutura

```text
commands/          o que você inicia: windows, macos, linux
app/
  windows/         painel e simulador (C#), scripts PowerShell
    vendor/        lugar para o ARCCONF, não incluído
  raidctl/         ferramenta de relatório (Rust): Cargo.toml, src, tests
  assets/          ícone e capa
docs/              traduções, imagens, guias
```

## Limites

- Testado com um controlador, um ASR81605ZQ sem discos. Relatórios com discos reais não foram testados.
- Não cria nem exclui arranjos reais, não altera o cache nem atualiza firmware.
- O simulador modela capacidade e falhas, não velocidade ou tempo de reconstrução.

**A seguir:** um app único para Windows e Linux, um mapa dos discos físicos, janelas em inglês.

## Autor e licença

Denis Gutsuliak ([d9911.org](https://d9911.org/)), 2026. Código e arte: [MIT](../LICENSE). ARCCONF, maxView, drivers e firmware pertencem ao fornecedor e não estão incluídos: [avisos de terceiros](THIRD-PARTY-NOTICES.md). Este projeto não é afiliado à Microchip nem à Adaptec.
