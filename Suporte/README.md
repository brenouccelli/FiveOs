# Suporte

Arquivos `.bat` para ativar e desativar partes do Windows na Fivem OS já instalada. Cada pasta tem dois: um **Ativar** e um **Desativar**.

## Como usar

1. Abra a pasta, clique no arquivo e baixe pela seta **Download raw file**. Cada arquivo funciona sozinho.
2. Dê dois cliques nele. Se o Windows perguntar, clique em **Run** e depois em **Yes**, para rodar como administrador.
3. Reinicie o PC. O UAC vale na hora, sem reiniciar. Na tela cheia exclusiva, basta fechar e abrir o jogo.

Para voltar atrás, rode o outro arquivo da mesma pasta.

## O que tem em cada pasta

| Pasta | Para que serve | Vem ativado? |
| :-- | :-- | :-- |
| [Anticheat](Anticheat) | CFG, SEHOP e ASLR, proteções que alguns anticheats pedem, como o do Valorant | Não |
| [Bluetooth](Bluetooth) | Fone, controle, teclado e mouse Bluetooth | Sim |
| [HD e SSD](HD%20e%20SSD) | SysMain e Prefetch. Ativar ajuda quando o Windows está num HD | Não |
| [Impressora](Impressora) | Serviços de impressão | Não |
| [Lanman Workstation](Lanman%20Workstation) | Abrir pastas de outros PCs da rede | Sim |
| [Notificacoes](Notificacoes) | Notificações e Central de Ações | Não |
| [Shell Hardware Detection](Shell%20Hardware%20Detection) | AutoPlay, a janela que aparece ao ligar um pendrive | Não |
| [Solucao de problemas](Solucao%20de%20problemas) | Diagnóstico do Windows e a página Troubleshoot em Settings | Não |
| [Tela cheia exclusiva](Tela%20cheia%20exclusiva) | FiveM e GTA&nbsp;V sem o FSO. Desativada, o Alt+Tab fica mais rápido | Sim |
| [UAC](UAC) | Pergunta de permissão de administrador | Sim |
| [VPN e PPPoE](VPN%20e%20PPPoE) | VPN do Windows e internet com usuário e senha, sem roteador | Sim |
| [WiFi](WiFi) | Rede sem fio | Sim |

## Antes de mexer

- **Impressora:** a ISO vem sem os drivers de impressora do Windows. Depois de ativar, instale o driver completo do site da marca. Mesmo assim, alguns modelos podem não instalar.
- **Anticheat:** o DEP fica ligado nos dois arquivos, porque o FACEIT não abre sem ele.
- **UAC:** desativado, qualquer programa vira administrador sem avisar.
- **WiFi, VPN e PPPoE:** desativar pode deixar o PC sem internet.
- **Bluetooth:** se o seu teclado ou mouse é Bluetooth, ele para de funcionar quando você desativa.
