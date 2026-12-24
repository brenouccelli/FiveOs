<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset=".github/banner-escuro.svg">
    <img src=".github/banner-claro.svg" width="100%" alt="Fivem OS v2: Windows 10 enxuto para jogar FiveM. Ao lado, a janela do primeiro login instala os programas, com uma barra de 0 a 100%">
  </picture>
</p>

<p align="center">
  <a href="https://drive.usercontent.google.com/download?id=1xQ86rdnqRHFPmn6DDgMioifTcH9t7WUP&amp;export=download&amp;confirm=t"><picture><source media="(prefers-color-scheme: dark)" srcset=".github/download-escuro.svg"><img src=".github/download-claro.svg" height="60" alt="Download"></picture></a>
</p>

<p align="center">1,51 GB · Windows 10 22H2, 64 bits · em inglês</p>

A **Fivem OS** é um Windows 10 enxuto, feito para jogar FiveM. No primeiro login, uma janela com uma barra de 0 a 100% instala os programas, aplica os ajustes e reinicia o PC sozinha.

## O que vem e o que não vem

| Programas | Ajustes | Não vem |
| :-- | :-- | :-- |
| FiveM e Rockstar Launcher | Plano de energia promax | Windows Update |
| Steam e Discord | FSO desligado no FiveM e no GTA V | Microsoft Store |
| Chrome e Spotify Lite | GTA V em prioridade alta | Defender (sem antivírus) |
| 7-Zip e K-Lite | Rede e USB sem economia de energia | Edge e OneDrive |
| Visual C++ 2015-2022 | Menos serviços e sem telemetria | Impressora e "Redefinir este PC" |

FiveM, Rockstar, Steam, Discord, Chrome e Spotify Lite são baixados no primeiro login, então o PC precisa de internet. O resto já vem na ISO. Bluetooth, Wi-Fi, controles e a pesquisa do Iniciar continuam funcionando.

## Como instalar

> [!WARNING]
> - **Sem arquivo de paginação.** Se o jogo fechar por falta de memória, ligue em *Advanced system settings › Performance › Advanced › Virtual memory*.
> - **Proteções desligadas:** Spectre/Meltdown, SEHOP e CFG. Cuidado com mod e programa baixado.
> - **Sem .NET Framework 3.5.** Só programas bem antigos pedem.

1. **Baixe a ISO.** Em Propriedades, ela tem 1.629.519.872 bytes.
2. **Grave no pen drive** com o Rufus (desmarque as opções do Windows que ele oferece) ou com o Ventoy.
3. **Instale do zero.** Dê boot pelo pen drive. Atualizar por cima não funciona.
4. **Espere o primeiro login.** Com internet, a barra vai até 100% e o PC reinicia sozinho.
5. **Instale o driver de vídeo** pelo site da NVIDIA, da AMD ou da Intel.

## Neste repositório

| Pasta ou arquivo | O que faz |
| :-- | :-- |
| [`Corrigir-ISO`](Corrigir-ISO) | Pega uma ISO da Fivem OS e gera a próxima versão ([LEIA-ME](Corrigir-ISO/LEIA-ME.txt)) |
| [`Salvar-ISO`](Salvar-ISO) | Gera a ISO de novo a partir do pen drive de instalação |
| [`Site`](Site) | O site de download |
| [`Patch-FiveM-OS`](Patch-FiveM-OS) | Conserta a pesquisa do Iniciar e o print num PC instalado com a ISO |
| [`consertar-windows.ps1`](consertar-windows.ps1) | Conserta o Iniciar e o print num Windows que não veio da ISO |
| [`modificar-iso.ps1`](modificar-iso.ps1) | Faz os consertos do Iniciar e do print direto numa ISO |
| [`Teste-Indexador`](Teste-Indexador) | Testa se a pesquisa do Iniciar funciona com o indexador desligado |
| [`Teste-Gerenciador.bat`](Teste-Gerenciador.bat) | Procura por que o Gerenciador de Tarefas dá erro ao fechar |

Para gerar uma ISO nova, deixe a `Fivem OS v2.iso` na pasta `Corrigir-ISO` (ou em Downloads), dê dois cliques no `Corrigir-ISO.bat` e aceite o pedido de administrador. A `Fivem OS v3.iso` sai ao lado dela. Precisa de uns 20 GB livres no `C:`.

## Criadores

**Ousado**, **Brenkz** e **QTA**

<sub>Projeto não oficial, sem ligação com a Microsoft, o FiveM (Cfx.re) ou a Rockstar Games.</sub>
