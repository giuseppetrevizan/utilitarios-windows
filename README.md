# utilitarios-windows

Scripts pequenos, em texto, para **Windows 10/11**. Não têm executável: você abre o `.cmd` e pode ler tudo o que ele vai fazer antes de rodar.

| Utilitário | Para que serve |
|------------|----------------|
| [`SilenciarDefender.cmd`](#silenciar-notificações-da-segurança-do-windows) | Para os avisos da Segurança do Windows / Defender. Mexe só nas notificações: o antivírus continua como está |
| [`LimparIA.cmd`](#desativar-ia-do-windows-e-liberar-espaço) | Menu em texto para desativar a IA do Windows 11 e liberar espaço em disco |

> Procurando o programa com janela, diagnóstico e abas? Ele fica no repositório **[otimizador-windows](https://github.com/giuseppetrevizan/otimizador-windows)**, que já faz tudo o que o `LimparIA` faz e muito mais.

## Download

Baixe o [**`.zip`** com todos os scripts](https://github.com/giuseppetrevizan/utilitarios-windows/archive/refs/heads/main.zip) (ou use o botão **Code → Download ZIP**) e extraia em qualquer pasta.

---

# Silenciar notificações da Segurança do Windows

Utilitário para **Windows 10/11** que desliga os avisos da Segurança do Windows (Defender) e do "Segurança e Manutenção". Isso inclui o aviso **"A proteção contra vírus está desativada"**, que continua aparecendo mesmo depois de desligar o Defender.

> O utilitário altera **só as notificações**. Ele não liga, não desliga e não remove o antivírus, e tudo pode ser desfeito pelo próprio menu.

---

## Por que os avisos continuam aparecendo?

Quem mostra esses avisos não é o antivírus. É a **Central de Segurança do Windows**, que fica vigiando o estado da proteção. Quando ela percebe que o Defender está desligado, avisa sem parar. Por isso desligar o Defender não resolve: é preciso desligar as notificações da Central.

---

## Como usar

1. Baixe o [**`.zip`**](https://github.com/giuseppetrevizan/utilitarios-windows/archive/refs/heads/main.zip) e extraia em qualquer pasta.
2. Dê **dois cliques** em **`SilenciarDefender.cmd`**.
3. Na janela do Controle de Conta de Usuário (UAC), clique em **Sim**. O utilitário precisa de permissão de administrador e pede sozinho.
4. No menu, digite **`1`** e aperte **Enter**.
5. Confira se todas as linhas aparecem como **`[OK]`**.
6. **Reinicie o computador.**

### Opções do menu

| Opção | O que faz |
|-------|-----------|
| **1** – Silenciar todas as notificações | Grava as configurações que desligam os avisos e escondem o ícone da bandeja |
| **2** – Restaurar notificações | Apaga todas as configurações gravadas pela opção 1, e o Windows volta ao padrão |
| **3** – Ver status atual | Mostra o valor de cada configuração (`não definido` significa padrão do Windows) |
| **0** – Sair | Fecha o utilitário |

> O Windows pode mostrar o aviso **"O Windows protegeu o computador"** (SmartScreen), porque o arquivo foi baixado da internet. Clique em **Mais informações → Executar assim mesmo**. Se preferir, antes de abrir: botão direito no arquivo → **Propriedades** → marque **Desbloquear** → **OK**.

---

## O que é alterado

Todas as alterações são valores no registro do Windows.

**Política de grupo** (a mesma de `gpedit.msc` → *Componentes do Windows → Segurança do Windows → Notificações*)

- `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Notifications`
  - `DisableNotifications = 1`: desliga todas as notificações
  - `DisableEnhancedNotifications = 1`: desliga também as notificações "não críticas"
- `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Systray`
  - `HideSystray = 1`: esconde o ícone com o "X" perto do relógio

**Preferências da Segurança do Windows**

- `HKLM\SOFTWARE\Microsoft\Windows Defender Security Center\Notifications`
  - `DisableNotifications` e `DisableEnhancedNotifications`
- `...\Virus and threat protection`
  - `SummaryNotificationDisabled`, `NoActionNotificationDisabled` e `FilesBlockedNotificationDisabled`
- `...\Account protection`
  - `DisableNotifications`, `DisableWindowsHelloNotifications` e `DisableDynamiclockNotifications`

**Central de notificações do usuário**

- `HKCU\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\<app>` → `Enabled = 0` para:
  - `Windows.SystemToast.SecurityAndMaintenance` (Segurança e Manutenção)
  - `Windows.Defender.SecurityCenter`
  - `Microsoft.Windows.SecHealthUI_cw5n1h2txyewy!SecHealthUI` (aplicativo Segurança do Windows)

---

## Problemas comuns

**Alguma linha aparece como `[FALHOU]`**
O utilitário não está rodando como administrador. Feche e abra de novo, e clique em **Sim** no UAC. Se continuar falhando, pode ser bloqueio de alguma política da empresa ou da escola (em computadores gerenciados, o administrador da rede controla essas configurações).

**Os avisos continuaram depois de silenciar**
Reinicie o computador. Algumas configurações só valem depois de reiniciar ou de sair e entrar de novo na conta.

**Uso uma conta comum e digito a senha de outra conta de administrador**
A parte da *central de notificações* (`HKCU`) é gravada na conta que aprovou o UAC, e não na sua. As outras configurações valem para o computador todo, então na maioria dos casos isso já basta.

**Quero manter o ícone da bandeja**
Abra o `SilenciarDefender.cmd` no Bloco de Notas e apague a linha que contém `HideSystray`.

**Quero voltar tudo como era**
Rode o utilitário de novo, escolha a opção **2** e reinicie o computador.

---

## Aviso

Sem notificações, o Windows **não vai avisar** se o computador ficar sem proteção ou se algo for bloqueado. Se você não usa outro antivírus, confira de vez em quando o estado da proteção no aplicativo **Segurança do Windows**.

---

# Desativar IA do Windows e liberar espaço

Utilitário para **Windows 11** que desliga os recursos de IA (Copilot, Recall, Click to Do e a IA do Paint e do Bloco de Notas), remove os apps e dados de IA e faz uma limpeza geral do disco.

> **Antes de começar, saiba quanto a IA ocupa:**
> - **Computador comum** (a grande maioria): a IA ocupa pouco, geralmente de algumas dezenas a poucas centenas de MB, quase tudo do app Copilot. O espaço que faz diferença costuma vir da **limpeza geral** (opção 4).
> - **Copilot+ PC** (notebooks novos com NPU, vendidos como "Copilot+"): esses guardam modelos de IA locais e capturas do Recall, que podem ocupar vários GB.
>
> Rode o **Diagnóstico** (opção 1) para ver os números do seu computador antes de apagar qualquer coisa.

## Como usar

1. Deixe **`LimparIA.cmd`** e **`LimparIA.ps1`** na **mesma pasta**.
2. Dê **dois cliques** em **`LimparIA.cmd`** e clique em **Sim** no UAC.
3. Escolha **`1`** (Diagnóstico) e veja o que ocupa espaço.
4. Use as outras opções conforme o que apareceu. Toda remoção pergunta **S/N** antes de apagar.
5. **Reinicie o computador** no final.

> O `.cmd` abre o PowerShell com permissão de executar o script **só nesta vez**. Não é preciso mudar a política de execução do Windows.

## Opções do menu

| Opção | O que faz | Altera algo? |
|-------|-----------|--------------|
| **1** – Diagnóstico | Mostra o espaço livre, os apps e modelos de IA instalados (com tamanho), o estado do Recall e o que mais ocupa espaço | Não |
| **2** – Desativar recursos de IA | Grava bloqueios no registro: Copilot, botão do Copilot na barra de tarefas, Recall, Click to Do, IA do Paint e do Bloco de Notas. Isso impede que voltem com as atualizações | Sim (reversível pela opção 5) |
| **3** – Remover apps e dados de IA | Desinstala os apps e modelos de IA encontrados, remove o recurso Recall e apaga as capturas do Recall. Pergunta item por item | Sim |
| **4** – Limpeza geral do disco | Apaga temporários, downloads do Windows Update, cache de entrega e relatórios de erro. Depois pergunta sobre os itens opcionais | Sim |
| **5** – Restaurar recursos de IA | Remove os bloqueios da opção 2 | Sim |

### O que a opção 3 pode remover

| Item | Pacote |
|------|--------|
| Copilot (app) | `Microsoft.Copilot` |
| Copilot (integração do Windows) | `Microsoft.Windows.Ai.Copilot.Provider` |
| Microsoft 365 Copilot | `Microsoft.MicrosoftOfficeHub`: é só o atalho/portal do Office. Word, Excel etc. **não** são afetados |
| Experiências de IA (Recall / Click to Do) | `MicrosoftWindows.Client.AIX` |
| Modelos de IA locais (Copilot+ PC) | `WindowsWorkload.*` |
| Recurso Recall | recurso opcional do Windows |
| Capturas do Recall | pasta `%LOCALAPPDATA%\CoreAIPlatform.00` |

Pacotes que o Windows marca como **protegidos** não são removidos. Eles aparecem como `[--] protegido pelo Windows`.

### Itens opcionais da opção 4 (sempre perguntam antes)

| Item | Observação |
|------|------------|
| Componentes antigos de atualizações (DISM) | Seguro, mas demorado (5 a 30 min) |
| Lixeira | Apaga de vez o que está nela |
| Windows anterior (`Windows.old`) | Costuma ocupar de 10 a 30 GB. Sem ele **não dá para voltar** à versão anterior do Windows |
| Hibernação (`hiberfil.sys`) | Libera mais ou menos o tamanho da memória RAM. Também desliga a Inicialização Rápida. Para religar: `powercfg /h on` |

No final de cada opção aparece o resumo: **espaço livre antes, agora e o total liberado**.

## Desfazer

- **Bloqueios de IA:** opção **5**, depois reinicie.
- **Apps removidos:** instale de novo pela **Microsoft Store** (ex.: "Copilot").
- **Recall:** em **Ativar ou desativar recursos do Windows**, marque **Recall** (só em Copilot+ PC).
- **Hibernação:** `powercfg /h on` em um prompt de administrador.
- **Lixeira, Windows.old, temporários:** não têm volta.

## Problemas comuns

**A janela abre e fecha na hora**
Confira se o `LimparIA.ps1` está na mesma pasta do `LimparIA.cmd`.

**Aparece `[FALHOU]` ao remover um app**
Alguns pacotes de sistema não aceitam remoção mesmo como administrador. Os bloqueios da opção 2 continuam valendo e deixam o recurso desligado.

**O Copilot voltou depois de uma atualização**
Rode a opção **2**. Ela impede o reaparecimento. A opção 3 sozinha só remove o que existe agora.

**O Copilot do Microsoft Edge continua aparecendo**
O Edge tem configuração própria: **Edge → Configurações → Copilot e barra lateral** → desligue as opções.

---

# Licença

[GPL-3.0](LICENSE). Você pode usar, estudar, modificar e redistribuir, desde que versões modificadas continuem abertas sob a mesma licença.

Este software é fornecido **sem nenhuma garantia**. Ele altera configurações do sistema: use por sua conta e risco.
