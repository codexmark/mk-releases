# Maré, por dentro

O shell do Mk: a ilha no alto da tela, os painéis que descem dela, o fundo, os
Ajustes, as boas-vindas e a tela de bloqueio. É Quickshell/QML numa pasta só,
sem subpastas de código: cada arquivo `.qml` com letra maiúscula é um tipo que
os outros usam pelo nome.

Este texto é para quem vai mexer no código. Para usar o Mk, veja o `README.md`
da raiz.

## Como ele sobe

O autostart do Hyprland (`config/hypr/mare/autostart.lua`) chama
`scripts/mare-start`. O script lê `"ui.scale"` de `<raiz>/ajustes.json`
(`<raiz>` é a pasta acima do shell, normalmente `~/.config/mk`; sem valor
válido, 0.85) e roda:

```
QT_SCALE_FACTOR=<escala> qs -p <pasta do shell>
```

A saída vai para `~/.cache/mk/mare.log` (ou `$XDG_CACHE_HOME/mk/mare.log`).

O tamanho da interface é a escala do Qt, então só muda num Maré novo: ao trocar
`ui.scale`, o `Settings.qml` chama `mare-start --restart` sozinho. À mão:

```
bash ~/.config/mk/shell/scripts/mare-start --restart
```

`shell.qml` é a raiz. Ele cria:

- um `Monitor` por tela (`Variants` sobre `Quickshell.screens`);
- uma `LockScreen` para todas as telas;
- uma referência ao `BatteryWatch`, só para o singleton ser carregado (um
  singleton que ninguém cita não existe).

`Monitor.qml` monta, para a sua tela, `Backdrop`, `Bar`, `Tide`,
`SettingsWindow` e `WelcomeWindow`, mais uma janela transparente
(`mare-outside`) que fecha o painel aberto quando você clica fora dele e da
ilha. É também ali que a ilha e o painel de cada tela são ligados
(`bar.islandX`/`islandW` → `Tide`, `tide.sheetW` → `Bar`). `Tide`, `SettingsWindow` e
`WelcomeWindow` recebem `active: focused`: os painéis só abrem no monitor em
foco. Com mais de uma tela isso nunca foi testado em hardware.

Instalado, o shell fica em `~/.config/mk/shell`, e não em
`~/.config/quickshell`: outro desktop pode recriar aquela pasta.

## As peças

| Arquivo | Camada (namespace) | O que é |
|---|---|---|
| `Backdrop.qml` | Background (`mare-backdrop`) | O fundo: a folha de desenho, a letra do workspace e, por cima, o papel de parede escurecido. A troca de imagem, em Ajustes › Fundo: "maré" (`shaders/tide.frag`: a imagem nova sobe atrás de uma frente ondulada com espuma de cobre), "tinta" (`shaders/ink.frag`: se espalha a partir da ilha, com a borda irregular), "folha" (`shaders/leaf.frag`: se desdobra da esquerda para a direita, com a sombra da dobra) ou "suave" (esmaece). Os três shaders têm os mesmos uniformes e o mesmo fio de cobre que some no fim. Com movimento reduzido, ou se o shader não carregar, esmaece; sem movimento troca na hora. Numa folha de assunto vazia mostra o assunto (`Folhas.js`). |
| `Bar.qml` | padrão (`mare-island`) | A ilha. Reserva 34 px (`barH`) para as janelas; a janela é mais alta para caber a onda do som, desenhada na GPU por `shaders/wave.frag` (um `ShaderEffect`; a conta da altura é o `Wave.at`, testado no node). O `.qsb` compilado vai no repositório; para recompilar (pacote `qt6-shadertools`), o comando está no cabeçalho do `.frag`, e `tests/qml/ilha.test.sh` confere que o `.qsb` é o do `.frag` atual. Expõe `islandX`/`islandW` (para onde ela vai) e recebe `sheetW`; abre painéis com `Mare.openAt(painel, x)`. |
| `Tide.qml` | Overlay (`mare-tide`) | O painel líquido que desce da ilha. Carrega o conteúdo do painel em `Mare.mode`. |
| `SettingsWindow.qml` | Overlay (`mare-settings`) | Os Ajustes: uma folha no meio da tela, não um painel da ilha. Aberta quando `Mare.mode === "settings"`. |
| `PolkitDialog.qml` | Overlay (`mare-polkit`) | O pedido de senha de administrador: o Maré é o agente de polkit da sessão (só um registra; o `hyprpolkitagent` fica instalado, de reserva). Cancela o pedido se a tela estiver bloqueada. |
| `WelcomeWindow.qml` | Overlay (`mare-welcome`) | As boas-vindas do primeiro login. Quem decide quando aparece é o `Welcome.qml`. |
| `LockScreen.qml` | bloqueio de sessão | `WlSessionLock` ligado a `Lock.locked`; cada tela ganha uma `LockSurface`. |
| `ScreenSaver.qml` | Overlay (`mare-saver`) | O descanso de tela: no lugar de dormir, a folha fica preta e a marca "Mk" é construída (como na tela de entrada), fica um tempo, some e volta noutro canto, com a hora embaixo. Liga quando `Mare.saver` é verdadeiro (o hypridle, pelo IPC `saver on`); qualquer tecla, clique ou movimento do mouse desliga. Não aparece com a tela bloqueada. |

Peças pequenas usadas pelos painéis: `PanelHeader`, `PillButton`, `MkField` (o campo sublinhado), `MkEmpty` (o estado vazio), `MkSlider`,
`MkToggle`, `Sparkline`, `IslandItem`, `TrayIcon`, `NotifIcon`.

### O estado: `Mare.mode`

Tudo gira em torno de uma string no singleton `Mare`:

- `"rest"`: só a ilha;
- um nome da lista `Mare.panels`: aquele painel está aberto;
- `"toast"` ou `"osd"` (`Mare.transients`): passageiros, voltam sozinhos para
  `"rest"` e não atropelam um painel aberto (`Mare.flash`).

`Mare.toggle`, `open`, `openAt` e `close` mudam o modo. `toggle`, `open` e
`openAt` ignoram um nome que não está em `panels`.

Três nomes da lista não seguem o caminho comum:

- `launcher` fica sempre carregado no `Tide` (o `Loader` `kept`), num canto de
  1 px, e só muda de lugar ao abrir. Não entra no `switch`.
- `settings` é desenhado pela `SettingsWindow`; para o `Tide`, é `"rest"`.
- `picker` não recebe teclado nem prende o foco.

Além disso, `project` só abre num workspace ligado a um projeto e que não
esteja marcado como livre (`Projects.free`). Fora disso o `Mare.mode` até vira
`"project"` (é o que o `state` devolve), mas o `Tide` o trata como `"rest"`
e nada aparece.

### Os painéis

Cada nome de `Mare.panels` é um arquivo, carregado pelo `Tide` quando o
`Mare.mode` vira esse nome (`settings` é a exceção: abre a `SettingsWindow`).

| Painel | Arquivo | O que mostra |
|---|---|---|
| `project` | `ProjectPanel.qml` | O projeto em foco: branch, mudanças, containers, portas e atalhos. |
| `volume` | `VolumePanel.qml` | Volume da saída padrão: arrastar na barra, clicar no ícone silencia. |
| `power` | `PowerPanel.qml` | Bateria e perfil de energia (power-profiles-daemon). |
| `network` | `NetworkPanel.qml` | Rede: o que está conectado, as redes Wi-Fi, detalhes da conexão e o DNS em vigor (a troca fica em Ajustes › DNS). |
| `calendar` | `CalendarPanel.qml` | O mês, com a semana começando no domingo. |
| `picker` | `PickerPanel.qml` | Escolher um projeto de `~/Work` para o workspace. Só abre quando chamado (`toggle picker`); fecha sozinho se o workspace ganhar janela. |
| `launcher` | `LauncherPanel.qml` | A busca: comandos do projeto, projetos, aplicativos, ajustes (cada ajuste, página e atalho) e a calculadora (`Calc.js`). Cada fonte é um provedor; a nota, a ordem (sem acento, cada palavra precisa casar) e o contrato de provedor estão no `Search.js`. |
| `switcher` | `SwitcherPanel.qml` | Alt+Tab: cartões com miniatura ao vivo, na ordem de uso. |
| `notifications` | `NotificationsPanel.qml` | Histórico de notificações e o não perturbe. |
| `session` | `SessionPanel.qml` | Bloquear, suspender (se Ajustes › Energia deixar), sair, reiniciar, desligar. |
| `media` | `MediaPanel.qml` | Tocando agora: capa, faixa, progresso e controles. |
| `bluetooth` | `BluetoothPanel.qml` | Liga o adaptador, lista e pareia aparelhos (com o `BluetoothPair.qml`). |
| `display` | `DisplayPanel.qml` | Brilho e luz noturna. |
| `system` | `SystemPanel.qml` | CPU, memória, disco e temperatura, com o último minuto em gráfico. |
| `clipboard` | `ClipboardPanel.qml` | Histórico da área de transferência (cliphist). Enter ou clique copia. Del ou segurar × apaga um item. Após armar a limpeza, deslize até o fim ou confirme no botão. Ctrl+Del arma a limpeza e um segundo Ctrl+Del confirma. |
| `wallpaper` | `WallpaperPanel.qml` | Os papéis de parede, 12 por página. |
| `capture` | `CapturePanel.qml` | Capturar uma área, a janela, a tela, ler o texto ou o QR de uma área, ou gravar um vídeo. |
| `emoji` | `EmojiPanel.qml` | Procurar um emoji (português ou inglês) e digitá-lo na janela em foco. |
| `controls` | `ControlsPanel.qml` | Os controles rápidos (Super + Esc): leituras da máquina, Wi-Fi e Bluetooth, perfil de energia, os modos (apresentação e jogo), volume e brilho, a sessão e os alternadores (luz noturna, cafeína, não perturbe, microfone). Cada bloco usa o singleton do painel dele e o título leva ao painel inteiro; os blocos ligam e desligam em Ajustes › Ilha. A lista de ações de sessão é a do `SessionActions.js`, a mesma do painel Sessão; a cafeína é o singleton `Caffeine` (um inibidor de ociosidade do systemd); os modos são do singleton `Modes`. |

Dois modos passageiros não são painéis e não aceitam `toggle`: `toast`
(`ToastView.qml`, a pílula cresce e a bolha acende junto ao ícone) e `osd` (`OsdView.qml`,
a pílula vira barra de nível quando o volume ou o brilho mudam).

Pedaços de páginas dos Ajustes com arquivo próprio: `SettingsMonitorsPage.qml`
(a página Monitores), `SettingsSleepBlock.qml` (os avisos no fim de Energia),
`SettingsUpdatesLast.qml` (como foi a última atualização) e
`SettingsDnsPage.qml` (a página DNS; as opções, a validação dos endereços e os
textos dela ficam no `Dns.js`, veja "A página DNS").

### Registrar um painel novo

Uma linha no registro, mais o arquivo do painel:

1. Crie `MeuPanel.qml`. A raiz precisa de `implicitWidth` e `implicitHeight`:
   é deles que o `Tide` tira o tamanho da forma.
2. Em `Panels.js`, acrescente `{ id: "meu", file: "MeuPanel" }` à lista
   `panels`. O `Mare.panels` vem dali, e o `Tide` carrega o arquivo pelo nome.
3. Ponha a linha na tabela de painéis acima (um teste confere).

Pronto: `ipc call mare toggle meu` já abre. Para abrir por tecla, acrescente a
ação em `config/hypr/mare/binds.lua` **e** em `Keybinds.js` (veja "Atalhos").
Para abrir por um item da ilha, chame `Mare.openAt("meu", x)` no `Bar.qml`.

O Esc fecha qualquer painel (`Keys.onEscapePressed` no `Tide`). Um painel com
campo de texto trata o Esc ele mesmo, antes.

## Singletons

Cada arquivo com `pragma Singleton` é dono de um pedaço do estado.

| Singleton | Estado que guarda |
|---|---|
| `Mare` | O modo da ilha (`mode`), a tela do painel aberto (`screen`, e `at` já resolvido entre as que existem), a posição de onde o painel desce (`originX`), o índice do Alt+Tab, o OSD, a página dos Ajustes, `uiScale`/`ignoreZone`. Tem o IPC. O painel fica numa tela só: a da ilha clicada, ou a em foco para os atalhos; o foco ir para outra tela não o leva junto, e a tela dele desligada o fecha (política no trecho puro, `tests/js/Mare.test.mjs`). |
| `Settings` | Os ajustes (`values` sobre `defaults`), o que a máquina tem (`caps`), o último erro (`lastError`) e os arquivos gerados. Veja "Ajustes". |
| `Theme` | Cores, famílias de fonte e a letra grega de cada workspace, e os tokens semânticos (estados `alert`/`error`/`night`, `boneA`/`copperA`, a escala de tipo `fs*` e de raio `radius*`; catálogo em [docs/design-mare.md](../../docs/design-mare.md)). Só leitura. As quatro superfícies vêm do `Chroma.js` (Ajustes › Fundo › Cor do papel de parede: "sutil" pega um pouco do tom da imagem, com a mesma luminosidade; "original" é a de sempre); o cobre, o texto e as linhas são a marca e não mudam. Grava o contrato `$XDG_STATE_HOME/mk/paleta.json` (versão 1), que o MkTunes lê. |
| `Motion` | Durações e curvas, multiplicadas por `motion.speed`, e os perfis: `reduced` ("Reduzir movimento" ou velocidade "sem") e `decorative` (nem reduzido nem modo jogo). Só leitura. |
| `Hypr` | Nenhum estado: é o único ponto que manda `dispatch` ao Hyprland (`exec`, `workspace`, `focusWindow`), no formato Lua ou no antigo conforme a sessão. |
| `Extensions` / `Extensions.js` | As extensões locais (`~/.config/mk/extensoes`, [docs/extensoes.md](../../docs/extensoes.md)): acha e valida os manifestos (API 1), guarda as ligadas (`extensions.enabled`) e diz o que roda; nada roda sem ser ligado, e `MK_SEM_EXTENSOES=1` não roda nenhuma. Os itens de busca entram na busca; um painel abre como `ext:<id>` por um `Loader` próprio do `Tide`. |
| `Liquid.js` | A geometria líquida, a mesma primitiva para a ilha (`Bar`, o contorno com os ombros côncavos) e para o painel que escorre dela (`Tide`, que também mostra o OSD e os avisos): `place` (onde o painel pousa, dentro da borda da ilha), `body` (o corpo desenhável a partir das molas: os lados não se cruzam, nada negativo, raios que cabem, gota curta quando estreito), `sheet`/`island` (os contornos) e `paint`. Testada no node. |
| `History` | O histórico da busca, opcional (Ajustes › Ilha › Lembrar o que eu abro, desligado de fábrica): quantas vezes e quando cada item foi aberto, em `Quickshell.statePath("busca.json")`, fora do `ajustes.json`. A busca soma `Search.boost` (cresce com as vezes, cai pela metade a cada 14 dias, no máximo 18) e mostra os três últimos com a busca vazia. Desligar apaga. |
| `Panels.js` | O registro dos painéis (issue 25): o id de cada um (o modo do `Mare`, o nome no IPC `toggle`) e o arquivo que o `Tide` carrega. O `Mare.panels` vem daqui e o `Tide` carrega pelo nome, sem `switch`: um painel novo é uma linha aqui. |
| `Folhas.js` | As folhas por assunto (α desenvolvimento, β infraestrutura, γ mídia, δ livre, ε personalizado): os nomes, o Lua que os Ajustes mandam (`require("mare.folhas").aplicar`) e a primeira folha de projeto (ζ). As classes de cada folha estão em `config/hypr/mare/folhas.lua`. |
| `Projects` | A ligação workspace → projeto (`bindings`, gravada no `workspaces.json` do estado do Quickshell), os repositórios em `~/Work` e o estado do projeto em foco (`info`). Para os sinais das folhas na ilha (issue 24), o resumo de cada projeto ligado a uma folha (`brief`, `leafState(id)`): um ponto em cima da letra quando há mudança no git (Ajustes › Ilha › Mudanças por gravar) e um traço quando há container ou porta no ar (Serviço no ar). Apagados, não em cobre (o cobre é o ponto de atenção, embaixo); sem projeto ou sem leitura, nenhum sinal. |
| `Notifs` | O servidor de notificações: a lista, o não perturbe (`dnd`) e o aviso na tela (`toastItem`). |
| `Caffeine` | A cafeína (`on`): enquanto ligada, um `systemd-inhibit --what=idle` segura o descanso de tela, o bloqueio e a tela apagada. Não é guardada. |
| `Modes` | O modo ligado (`mode`: `""`, `"present"` ou `"game"`) e o que ele mudou (`ledger`), para devolver na saída. Veja "Modos". Não é guardado. |
| `Lock` | A tela de bloqueio: `locked`, a senha digitada, a conversa com o PAM e os números da animação. |
| `Welcome` | As boas-vindas: `shown`, `step`, `paused` e o "já vi" (`<raiz>/.bem-vindo`). |
| `Wallpaper` | O papel de parede em uso, a cor tirada dele (`primary`, `hue`) e a lista de imagens. Uma instalação nova nasce com o de fábrica (`factory`, o Maré dos autorais), aplicado uma vez só; quem já usava o Mk não o recebe (`migrations/user/20261128-papel-de-fabrica.sh`). Tem um IPC próprio. |
| `Display` | Brilho (`brightnessctl`) e luz noturna (`hyprsunset`), com o horário automático. |
| `Monitors` | As telas para a página Monitores: o que o Hyprland tem (`live`), o rascunho (`draft`) e a contagem de 15 s depois de aplicar. Gera o texto do `<raiz>/monitores.lua`; quem grava é o `scripts/mare-monitors trial`. |
| `Keyboard` | Os layouts do teclado principal e qual está ativo. |
| `Media` | O player MPRIS em destaque. |
| `Sound` | O espectro do som que está tocando (`levels`, `energy`) e o rastro dele (`trail`), para as duas linhas da onda da ilha; as contas estão no `Wave.js`. A cada quadro prepara, uma vez para todas as telas, o que o shader da onda recebe: as 28 faixas em sete `vec4` (`levelVecs`, `trailVecs`) e o contraste do quadro (`levelContrast`, `trailContrast`). O `cava` só roda enquanto algum programa toca (um link ativo saindo de um stream de reprodução no PipeWire; player pausado não conta) e mais 4 s depois. |
| `Stats` | CPU, memória, temperatura, rede e disco a cada 2 s, com o histórico dos gráficos e o `alert`. Lê `/proc/stat`, `/proc/meminfo`, `/proc/net/dev` e o sensor direto (`FileView`), sem processo; o disco e qual é o sensor vêm do `mare-stats lento`, a cada minuto. A GPU (ocupação e memória de vídeo) vem do `gpu_busy_percent` da placa, quando ela diz (hoje, amdgpu); nas outras fica −1 ("indisponível") e o painel Sistema não mostra o bloco. O IPC `stats` mostra as leituras em JSON. |
| `Weather` | O clima (`data`), renovado a cada 30 min. |
| `Updates` | O resultado da última procura por atualizações (`info`) e se a ilha deve acender (`badge`). |
| `Vpn` | Há túnel aberto e qual (`status`). |
| `Capture` | A gravação da tela em andamento (`recording`, `seconds`) e se dá para gravar (`available`, `reason`). |
| `BluetoothPair` | O pareamento em andamento, que precisa sobreviver ao painel fechado. |
| `BatteryWatch` | Os avisos de bateria fraca já dados (20% e 8%). |

## IPC

Os atalhos do Hyprland, o `hypridle` e o comando `mk` falam com o Maré por
aqui. O alvo é `mare`, declarado no `IpcHandler` do `Mare.qml`.

| Função | Argumentos | O que faz |
|---|---|---|
| `media` | `action` | O player em destaque: `estado` (JSON com player, faixa, se toca, posição, os players), `toggle`, `next`, `previous`, `seek:<s>`. O `bin/mare-media-check` usa para conferir o Maré com players MPRIS falsos. |
| `extension` | `id`, `action` | As extensões locais: `on`, `off` ou `estado` de uma; `extension todas estado` lista as achadas. Veja `docs/extensoes.md`. |
| `toggle` | `panel` | Abre o painel na tela em foco; se já é ele que está aberto nessa tela, fecha; aberto em outra tela, vem para esta. |
| `toggleAt` | `panel`, `x` | O mesmo, descendo embaixo da posição `x` da tela, como um clique na ilha. |
| `close` | | Volta para `rest`. |
| `state` | | Devolve o modo atual. |
| `settings` | `page` | Abre os Ajustes na página dada; `""` abre na última. |
| `set` | `key`, `value` | Muda um ajuste, como o painel faria. Devolve `chave = valor`, ou `ajuste desconhecido: ...`. |
| `switcher` | `direction` | Alt+Tab: `prev` volta; qualquer outro valor avança. |
| `shot` | `mode` | Captura sem abrir painel: `copiar`, `area`, `janela`, `tela` ou `ler` (copia o texto, ou o que um QR code diz, em vez da imagem). |
| `record` | | Começa ou para a gravação da tela. |
| `lock` | | Bloqueia a tela. |
| `welcome` | `action` | `abrir`, `continuar`, `fechar`, `fim`, `seguir`, `voltar` ou `estado`. Devolve o estado da folha. |
| `here` | `cmd` | Roda um programa no diretório do projeto em foco. |
| `volume` | `change` | `+5`, `-5` (em %) ou `mute`. |
| `brightness` | `change` | `+5` ou `-5` (em %). |
| `dnd` | | Liga ou desliga o não perturbe; devolve o novo valor. |
| `present` | | Liga ou desliga o modo apresentação; devolve se ficou ligado. |
| `game` | | Liga ou desliga o modo jogo; devolve se ficou ligado. |

Os painéis que `toggle` aceita são os de `Mare.panels`: `project`, `volume`,
`power`, `network`, `calendar`, `picker`, `launcher`, `switcher`,
`notifications`, `session`, `media`, `bluetooth`, `display`, `system`,
`clipboard`, `wallpaper`, `settings`, `capture`, `emoji`.

Um exemplo de cada:

```
qs -p ~/.config/mk/shell ipc call mare toggle calendar
```

```
qs -p ~/.config/mk/shell ipc call mare toggleAt volume 800
```

```
qs -p ~/.config/mk/shell ipc call mare close
```

```
qs -p ~/.config/mk/shell ipc call mare state
```

```
qs -p ~/.config/mk/shell ipc call mare stats
```

```
qs -p ~/.config/mk/shell ipc call mare settings janelas
```

```
qs -p ~/.config/mk/shell ipc call mare set hypr.gapsIn 10
```

O `set` responde na hora, com o que o esquema aceitou. Um ajuste que vai ao
Hyprland e mudou de valor responde `(aguardando o hyprland: confira com status)`: o Hyprland
pode recusar depois, e o valor volta ao que era. O `status` diz como ficou
(`aguardando: ...`, `erro: ...` ou `ok`):

```
qs -p ~/.config/mk/shell ipc call mare status
```

```
qs -p ~/.config/mk/shell ipc call mare switcher next
```

```
qs -p ~/.config/mk/shell ipc call mare shot area
```

```
qs -p ~/.config/mk/shell ipc call mare record
```

```
qs -p ~/.config/mk/shell ipc call mare lock
```

```bash
qs -p ~/.config/mk/shell ipc call mare saver toggle
```

```
qs -p ~/.config/mk/shell ipc call mare welcome estado
```

```
qs -p ~/.config/mk/shell ipc call mare here lazygit
```

```
qs -p ~/.config/mk/shell ipc call mare volume +5
```

```
qs -p ~/.config/mk/shell ipc call mare brightness -5
```

```
qs -p ~/.config/mk/shell ipc call mare dnd
```

```
qs -p ~/.config/mk/shell ipc call mare present
```

```
qs -p ~/.config/mk/shell ipc call mare game
```

Sobre o `set`: o valor passa por `JSON.parse` (`10`, `false`, `0.85`); se
assim não serve, vale como texto (`set hypr.kbLayout us`). Ele valida pelo
mesmo contrato do painel e do carregamento (`Schema.check`, a mesma regra do
`valid`/`clean`): chave que não existe, tipo errado (`"0.5"` não é `0.5`),
fora do `min`/`max` ou opção que a linha não tem são recusados sem mudar nada,
nem o arquivo nem a tela, e a resposta começa com `recusado:` e diz o motivo.
Com o `ajustes.json` ilegível (`Settings.broken`) também é recusado. `get
<chave>` devolve o valor que vale agora, em JSON.

O que se lê dentro do Maré (`Settings.get`) também já passou pelo esquema: um
valor mexido à mão no `ajustes.json` que a linha não aceita vale o de fábrica,
no Maré e no Lua do Hyprland igual.

Há um segundo alvo, `wallpaper`, no `Wallpaper.qml`: `set <caminho>`, `random`
e `get`.

```
qs -p ~/.config/mk/shell ipc call wallpaper random
```

## Modos

Dois alternadores para quando o desktop tem de sair do caminho, no singleton
`Modes` (`Modes.qml`), com a conta em `Modes.js`:

| Modo | Atalho | IPC | O que faz enquanto durar |
|---|---|---|---|
| apresentação | `Super + Shift + P` | `present` | Liga o não perturbe (`Notifs.dnd`) e segura a ociosidade (`Caffeine.on`). |
| jogo | `Super + Shift + G` | `game` | O mesmo, mais: perfil de energia em "desempenho" (se o power-profiles-daemon oferecer) e animações, desfoque e sombra do Hyprland desligados. |

Também ligam e desligam na linha "modo" dos Controles; ligado, a ilha mostra
o ícone do modo em cobre (um clique desliga). São exclusivos: ligar um desliga
o outro. Nenhum é guardado: sessão nova começa desligada.

**O estado de antes.** Ao ligar, o `Modes.js` anota cada interruptor que o
modo mudou (`{ before, set }`) e não anota o que já estava como o modo quer.
Ao desligar, volta só o que foi anotado: o não perturbe que já estava ligado
continua ligado. Se a pessoa mexe num deles à mão durante o modo, a anotação
some (`reconcile`, chamado a cada mudança de `Notifs.dnd`, `Caffeine.on` e
`PowerProfiles.profile`) e o modo não desfaz a escolha dela. Trocar de um modo
para o outro mantém o "antes" original.

**O Hyprland, no modo jogo.** O Lua (`hyprOff`, `hyprBack`) é um `hl.config`
mandado por `hyprctl eval`, como o dos Ajustes, e fica em `Settings.overlay`
enquanto o modo dura: todo eval dos Ajustes termina com ele, então mexer na
Velocidade no meio do jogo não religa as animações. Nada disso vai para o
`ajustes.lua`. Na saída, as animações voltam ao que a Velocidade dos Ajustes
diz. Desfoque e sombra não têm ajuste no Mk (de fábrica são desligados): o
modo lê os dois com `hyprctl -j getoption` ao ligar, desliga só o que estava
ligado (alguém ligou no `user.lua`) e religa só isso na saída. Se a leitura
não der em nada, não mexe.

Se o Maré for reiniciado com o modo jogo ligado, as anotações se perdem e o
Hyprland fica sem animações até um `hyprctl reload` ou o próximo login.

## A pasta `scripts/`

O QML não lê `/proc` nem conversa com `nmcli`: chama um script, que responde em
JSON (ou em linhas). Nenhum usa sudo; dois pedem a senha de administrador,
pelo `pkexec`: o `mare-printers`, quando o CUPS recusa uma ação, e o
`mare-dns`, para gravar o DNS em `/etc`.

| Script | O que faz | Quem chama |
|---|---|---|
| `mare-start` | Inicia o Maré com a escala dos Ajustes; `--restart` fecha o que está rodando, inicia outro e devolve o teclado à janela em uso. | `autostart.lua`, `Settings.qml` (ao trocar `ui.scale`), `bin/mk-update`, `mk reiniciar-mare` |
| `mare-look` | Aplica ícones, cursor e fontes por `gsettings`, sem desfazer a escolha de outro desktop. | `autostart.lua` |
| `mare-env` | Leva o tema GTK e as outras variáveis do `env.lua` ao systemd e ao D-Bus, pelo `uwsm finalize`, para os apps que não nascem do Hyprland (o seletor de arquivos, o Nautilus chamado por outro programa); reinicia o portal GTK. Só age no Hyprland da sessão. | `autostart.lua` |
| `mare-caps` | Imprime `{"touchpad", "bateria", "brilho"}`: o que a máquina tem. | `Settings.qml`, uma vez ao subir |
| `mare-about` | JSON com os detalhes da máquina. | `SettingsWindow.qml` (página Sobre) |
| `mare-stats` | Leituras cruas de CPU, memória, rede, temperatura e disco da raiz, uma por linha; `lento` dá só o disco e o caminho do sensor. | `Stats.qml` (`lento`), a cada minuto |
| `mare-project` | JSON do projeto: branch, arquivos mexidos, runtime, containers, portas. | `Projects.qml`, a cada 5 s |
| `mare-projects-brief` | O resumo de vários projetos de uma vez: `{ dir: { dirty, up } }` (mudança no git; container ou porta no ar). `dirty` nulo quando não dá para saber. Um `docker ps`, um `ss` e um `git status` por pasta, com prazo. | `Projects.qml`, uma vez por minuto e depois de trocar de folha, só com algum sinal de folha ligado e alguma folha com projeto |
| `mare-weather` | JSON do clima, via Open-Meteo, com o lugar (`city`, `country`, `lat`, `lon`). A cidade vem de `~/.config/mare/city` ou do fuso horário. Um portal cativo respondendo no lugar vira `{"error": "resposta inesperada"}`. | `Weather.qml`, a cada 30 min; o `Backdrop.qml` escreve o lugar na folha (`Place.js`) |
| `mare-extensions` | Lista as extensões de uma pasta: uma linha JSON por manifesto (`{"dir", "manifesto"}` ou `{"dir", "erro"}`), sem rodar nada delas. | `Extensions.qml` |
| `mare-cava` | Roda o `cava` e imprime uma linha de faixas (0 a 100) por quadro. A configuração é uma por Maré (`$XDG_RUNTIME_DIR/mare-cava.<pid do qs>.conf`), e as de um Maré que já morreu são apagadas. | `Sound.qml` |
| `mare-palette` | Imprime a cor principal de uma imagem. | `Wallpaper.qml` |
| `mare-battery` | JSON com ciclos, saúde e limite de carga da bateria. | `PowerPanel.qml` |
| `mare-net` | JSON da conexão em uso: interface, IP, gateway, DNS. | `NetworkPanel.qml` |
| `mare-dns` | O DNS de todas as redes: `estado` (a opção em vigor e os servidores em uso), `aplicar <provedor>` ou `aplicar outro <ip>...`, `limpar` (volta para o da rede), `testar` (um nome resolve?) e `soltar` (tira o DNS fixo da conexão em uso). | `SettingsDnsPage.qml`; `NetworkPanel.qml` (`estado`) |
| `mare-wifi` | Redes Wi-Fi guardadas: `list-saved`, `forget`, `autoconnect`. | `NetworkPanel.qml` |
| `mare-wifi-qr` | Gera o PNG do QR code do Wi-Fi atual e imprime o nome da rede. O PNG contém a senha. | `NetworkPanel.qml` |
| `mare-vpn` | VPNs do NetworkManager: `list`, `status`, `up`, `down`, `delete`, `autoconnect`, `check`, `import`, `ask`, `watch`. | `Vpn.qml` (`status`, `watch`), `SettingsVpnPage.qml` |
| `mare-shot` | Captura de tela (`copiar`, `area`, `janela`, `tela`); `ler` copia o texto (tesseract) ou o QR code (zbar) de uma área, sem guardar a imagem; `pasta` e `gravacao` só respondem. | `Capture.qml` |
| `mare-emoji` | `pick` copia (e digita, com `wtype`) o emoji; `tem-wtype`; `gerar` refaz o `Emoji.js`. | `EmojiPanel.qml`; `gerar` é para quem mantém o Mk |
| `mare-monitors` | `list` lê as telas; `trial` grava o `monitores.lua`, recarrega o Hyprland e deixa um vigia; `keep` e `revert` respondem ao vigia. | `Monitors.qml` |
| `mare-default-apps` | Apps padrão: `list`, `set`, `terminal`, `open`. | `SettingsAppsPage.qml`; `binds.lua` (`open navegador`) |
| `mare-sleep` | Como a máquina pode dormir: `status` (JSON: suspender permitido ou não, placas com defeito conhecido ao voltar da suspensão); `now` dorme do jeito escolhido em `power.sleep`. | `mare-caps`, `config/hypr/hypridle.conf` |
| `mare-devtools` | Roda o `scripts/user/mise-tools.sh` num terminal e espera o Enter. | `Welcome.qml`, `mk ferramentas` |
| `mare-gamepad` | O controle Xbox e o driver xone: `status` (JSON), `install` e `remove` (interativos, num terminal). | `SettingsGamepadPage.qml` |
| `mare-printers` | Impressoras do CUPS: `status`, `find`, `add` e as outras ações da página. | `SettingsPrintersPage.qml` |
| `mare-updates` | Procura atualizações do Mk, do Arch e do AUR e responde em JSON. | `Updates.qml`, `bin/mk-update` |

O cabeçalho de cada script traz o formato exato da saída. Do QML, chame sempre
por `Quickshell.shellPath("scripts/mare-...")`, com `bash` na frente.

Nunca testados em hardware de verdade: impressoras reais (`mare-printers`),
importar VPN (`mare-vpn import`), parear Bluetooth (`BluetoothPair.qml`), mais
de um monitor (`mare-monitors`) e a troca de DNS com o NetworkManager e a
janela de senha de verdade (`mare-dns`).

### A página DNS

Ajustes › DNS (`settings dns`) troca o servidor de nomes de todas as redes de
uma vez. São três peças:

- `Dns.js`: a tabela de opções (da rede, Cloudflare, Cloudflare família, Quad9,
  Google, AdGuard, outro), a validação do que se escreve em "outro" (IPv4 e
  IPv6 de verdade, no máximo quatro) e os textos da página. Puro, testado em
  `tests/js/Dns.test.mjs`.
- `scripts/mare-dns`: lê o estado sem privilégio e pede a troca.
- `system/mk/mk-dns`, instalado em `/usr/lib/mk/mk-dns` (pelo instalador, pelo
  `mk-update` e por uma migração): o ajudante que roda como root, pelo
  `pkexec`. Só aceita endereços IP (confere de novo, do lado do root), grava
  um arquivo só, `/etc/NetworkManager/conf.d/90-mk-dns.conf`, e roda
  `nmcli general reload conf` e `nmcli general reload dns-rc` (o nmcli recusa os dois juntos). O `mare-dns` recusa um ajudante que não
  seja do root.

O arquivo usa o DNS global do NetworkManager (`[global-dns-domain-*]`): vale
para todas as conexões e não mexe em nenhuma. "Da rede" apaga o arquivo; de
fábrica ele não existe.

Como nas Impressoras, a janela de senha ficaria atrás da folha dos Ajustes:
ao ler `{"elevating":true}` a página fecha a folha. A troca corre num processo
à parte, que depois testa se um nome resolve (`getent hosts archlinux.org`,
5 s) e reabre os Ajustes na página, com o resultado. Se não resolver, a página
oferece "voltar para o da rede".

O que fica de fora, e a página diz: DNS cifrado (DoT/DoH), que o
NetworkManager sozinho não faz (precisaria do systemd-resolved); e uma VPN
ligada pode impor o DNS dela. O Mk antigo trocava o DNS por conexão, no painel
de rede; uma conexão que ficou com DNS fixo aparece na página, com o botão
"soltar".

## Ajustes

### Onde os valores ficam

Tudo fica em `<raiz>` (a pasta acima do shell, normalmente `~/.config/mk`),
fora das pastas que a atualização troca.

| Arquivo | Quem escreve | O que tem |
|---|---|---|
| `ajustes.json` | `Settings.qml` | Só o que saiu da fábrica, como `{ "chave": valor }`. É a fonte. |
| `ajustes.lua` | `Settings.qml` | O Lua das linhas com `hypr`. O `hyprland.lua` carrega no login. Gerado: não edite. |
| `hypridle.conf` | `Settings.qml` | Os tempos da página Energia (chaves `idle.*`). Gerado. |
| `atalhos.lua` | `SettingsKeybindsPage.qml` | As trocas de atalho. O `binds.lua` lê. |
| `monitores.lua` | `scripts/mare-monitors trial`, com o texto que o `Monitors.qml` gera | Uma regra `hl.monitor` por saída. Carregado depois do `ajustes.lua`. |
| `.bem-vindo` | `Welcome.qml` | Existe = as boas-vindas já foram vistas. |

`Settings.get(chave)` devolve o valor gravado ou o de fábrica.
`Settings.set(chave, valor)` grava (400 ms depois do último toque, para um
slider arrastado não escrever a cada pixel); um valor igual ao de fábrica some
do arquivo.

Numa linha com `hypr`, o `set` também manda o Lua ao Hyprland com `hyprctl
eval`. O `ajustes.lua` só é regravado se o Hyprland aceitar. Se recusar, o
valor volta ao que era e o motivo aparece em `Settings.lastError`.

Um `ajustes.json` ilegível não é sobrescrito: fica onde está, uma cópia vai
para `ajustes.json.quebrado`, `Settings.broken` fica verdadeiro e nada é
gravado até a pessoa escolher começar do zero (aí o `ajustes.json` é regravado
e a cópia fica). Se ele quebra com o Maré já rodando (uma edição à mão pela
metade), os valores que valiam continuam valendo, na tela e no Hyprland, até o
arquivo voltar a ser lido ou a pessoa começar do zero; só na subida, sem nada
lido antes, vale o de fábrica. A gravação é atômica (o `FileView` grava num
temporário e troca), então uma queda no meio não deixa o arquivo pela metade.

### Uma linha

As páginas são dados. Em `SettingsSchema.js`, `groups` lista as páginas,
`blurbs` tem o texto de cada uma e `rows` tem as linhas. O painel desenha todas
do mesmo jeito e a busca procura em todas.

| Campo | Para quê |
|---|---|
| `page` | A chave da página (como em `groups`). |
| `group` | O título do bloco dentro da página, em maiúsculas. |
| `key` | Onde o valor fica no `ajustes.json`. |
| `label`, `desc` | O nome e a linha de explicação. |
| `ctl` | `"switch"`, `"slider"` ou `"choice"`. |
| `def` | O valor de fábrica. Tem de ser o que o Mk usa sem `ajustes.json`. |
| `min`, `max`, `step`, `unit` | Para `slider`. Unidades que o painel formata: `%`, `px`, `ms`, `/s`, `s`, `K`, `h`, `min` (onde 0 vira "nunca"). |
| `options` | Para `choice`: `[ { v: valor, label: "texto" } ]`. |
| `hypr` | O campo do Hyprland que a linha muda, como `"general.gaps_in"`. Sem ele, a linha é só do Maré. |
| `kw` | Palavras para a busca que o texto não usa. |
| `quando` | `{ "outra.chave": valor ou [valores] }`: a linha só aparece assim. |
| `precisa` | `"touchpad"`, `"bateria"` ou `"brilho"`: a linha some se o `mare-caps` disser que a máquina não tem. |

Um `hypr` que começa com `@` (`@animations`, `@kb_options`, `@monitor.scale`)
não vira um campo de `hl.config` direto: entra no Lua por código próprio em
`hyprCode`, `hyprTable` e `animationCode`. Se criar outro, escreva esse código.

Chaves sem linha desenhada (as que uma página própria ou um painel gravam)
ficam em `hidden`, só com o valor de fábrica: hoje `apps.terminal`,
`emoji.recent` e `emoji.tone`. Sem isso o `ipc call mare set` recusa a chave.

### Acrescentar uma linha

1. Ponha o objeto em `rows`, junto das outras da página:

   ```js
   { page: "ilha", group: "CONTEÚDO", key: "island.showAlgo", label: "Algo",
     desc: "Uma frase curta", ctl: "switch", def: true, kw: "sinônimos" },
   ```

2. Leia o valor onde ele importa:

   ```qml
   visible: Settings.get("island.showAlgo")
   ```

Não há terceiro passo: a linha aparece na página, entra na busca, ganha a
marca de "mudado" e entra no voltar à fábrica da página (`Settings.reset`). Com `hypr: "secao.campo"`, o valor também vai para o
Hyprland e para o `ajustes.lua`, sem mais código.

As animações em `SettingsSchema.js` (`animations`) repetem as de
`config/hypr/mare/motion.lua`. Mudou lá, mude aqui.

### Acrescentar uma página

Uma página só de linhas:

1. Em `groups`, acrescente `{ key: "minha", name: "Minha página", num: "19" }`
   ao grupo certo.
2. Em `blurbs`, a frase que fica no alto dela.
3. As linhas em `rows`, com `page: "minha"`.

Uma página com conteúdo próprio (uma lista, um editor, um mapa das telas):

1. Os passos 1 e 2 acima, com o arquivo na própria página do registro:
   `{ key: "minha", name: "Minha página", num: "19", file: "SettingsMinhaPage" }`.
   O `SettingsWindow` não tem lista à parte: lê `Schema.pageFile(page)`.
2. Crie `SettingsMinhaPage.qml`. A raiz recebe a largura da folha e pede a
   altura que o conteúdo precisar (as que existem são `ColumnLayout`).

O `Loader` `pageLoader` carrega `<nome>.qml` só enquanto a página está aberta.
Se a raiz declarar `property string flashKey`, ela recebe a chave que a busca
pediu, para destacar a linha (veja `SettingsKeybindsPage.qml`).

Uma página própria pode ter linhas em `rows` também: elas são desenhadas antes
do conteúdo do arquivo. Para guardar um valor sem linha, ponha a chave em
`hidden`.

Para abrir direto nela:

```
qs -p ~/.config/mk/shell ipc call mare settings minha
```

## Atalhos

A lista de atalhos existe em dois lugares, e os dois têm de ficar iguais:

- `config/hypr/mare/binds.lua`: a tabela `actions`, com o `run` (o que o
  atalho faz). É quem cria os `hl.bind`.
- `shell/mare/Keybinds.js`: a mesma tabela sem o `run`, para a página Atalhos,
  a busca dos Ajustes e as boas-vindas.

Mesmos `id`, na mesma ordem, com o mesmo `group`, `desc`, `combo` e marcas
(`required`, `fixed`, `family`), as mesmas `families` e a mesma lista
`everywhere`. Para conferir, na raiz do repositório:

```
bin/check-keybinds
```

Precisa do `node`. Sai com 1 e diz o que diverge.

O que o usuário troca fica no `ajustes.json`, na chave `keybinds`, como
`{ "id": "COMBO" }` (`""` desliga o atalho), e é gravado em
`<raiz>/atalhos.lua`. Esse arquivo é só dados: o `binds.lua` o lê ao criar os
atalhos, e o `hyprland.lua` não o carrega. Na sessão aberta, a página aplica
com `hyprctl eval 'require("mare.binds").apply({...})'` e depois confere com
`hyprctl -j binds` se o Hyprland ficou com o que foi pedido. Se o `eval` não
responde `ok` (uma sessão cuja config ainda não tem o `apply()`), a página roda
`hyprctl reload`; se isso também falhar, o estado fica "gravado; vale no
próximo login".

## Cores e movimento

`Theme.qml` tem as cores (superfícies de `ground` a `raised`, linhas
`hairline`/`line`/`wash`, texto de `text` a `textFaint`, e `copper`, o destaque
da paleta ativa), as famílias (`serif`, `sans`, `mono`, `icons`, cada uma com uma
reserva se a fonte do Mk faltar) e `wsName(id)`, a letra grega do workspace.
Não escreva cor nem nome de fonte direto num painel.

Em **Ajustes › Aparência › Tema do Maré**, a paleta de `ThemePalettes.js` e o
acabamento são escolhas independentes. Folha com acabamento sólido é o padrão.
Os dois vidros usam um degradê com transparência e pedem desfoque ao compositor
nas regiões da ilha, dos painéis e da folha de Ajustes. O modo jogo suspende o
desfoque até sair do modo.

`Motion.qml` tem as durações (`fast`, `base`, `slow`, `enter`, `exit`,
`spatial`, `content`) e as curvas (`curve`, `enterCurve`, `exitCurve`,
`spatialCurve`). Todas as durações são multiplicadas por `motion.speed` dos
Ajustes; com "sem" (0), viram zero. Use-as em vez de números soltos, senão a
escolha de velocidade não vale para o que você fez.

Os perfis (issue 15): `Motion.reduced` vale com "Reduzir movimento" (Ajustes ›
Movimento, `motion.reduce`) ou com a velocidade "sem"; nele a `spatialCurve`
chega sem passar do ponto, e as transições continuam (são o retorno do que se
fez). `Motion.decorative` é falso no reduzido e no modo jogo: **todo enfeite
que se mexe sozinho** (loop infinito, a onda do som) roda só com ele, e,
parado, fica no estado de repouso (aceso, não congelado no meio do pulso):
anime uma propriedade à parte e use `opacity: Motion.decorative ? pulso : 1`.
O `tests/qml/movimento.test.sh` reprova um `loops: Animation.Infinite` novo
que não siga isso. Com música, no aninhado: normal 2,5% de CPU mais o `cava`;
reduzido 0,13% e modo jogo 0,07%, sem `cava`.

## Testar sem mexer na sua tela

`bin/dev-shot` sobe um Hyprland aninhado, roda nele uma **cópia** do shell,
manda os comandos de IPC que você pedir, tira uma captura e mostra os avisos do
log.

```
bin/dev-shot <saida.png> "settings monitores"
```

```
bin/dev-shot <saida.png> "toggle launcher" "close" "toggleAt volume 800"
```

Cada argumento depois do arquivo é o que viria depois de `ipc call mare`.

Antes, esconda a janela do Hyprland aninhado com uma regra no seu Hyprland
(some no próximo reload):

```
hyprctl eval 'hl.window_rule({ match = { class = "^aquamarine$" }, workspace = "special:mkdev silent" })'
```

O que saber:

- Sai com 1 se o log do Maré tiver erro de QML, e os lista. Sai com 2 se o
  Hyprland aninhado não subir.
- Com a janela escondida, o compositor não desenha quadros novos e a captura
  não sai ("captura: indisponível"). O log ainda vale. Para ver a imagem, deixe
  a janela visível.
- Como o shell é uma cópia numa pasta temporária, os ajustes mexidos no teste
  ficam nela e somem no fim: o seu `ajustes.json` não é tocado.
- Roda sempre com `QT_SCALE_FACTOR=0.85`.
- As boas-vindas não aparecem, a não ser com `MK_DEV_WELCOME=1`.

| Variável | Para quê | Padrão |
|---|---|---|
| `MK_DEV_SHELL` | A pasta do shell a copiar | `shell/mare` do repositório |
| `MK_DEV_WAIT` | Segundos de espera depois de cada comando | `1.5` |
| `MK_DEV_SIZE` | Tamanho da tela aninhada | `1600x900` |
| `MK_DEV_WELCOME` | Qualquer valor mostra as boas-vindas | vazio |

Rodar `qs -p shell/mare` direto do repositório, dentro da sua sessão, não é um
teste isolado: ele é um segundo Maré na sua tela, e a `<raiz>` dele passa a ser
`shell/`, onde o `ajustes.json` seria gravado.

## Armadilhas

**Arquivo de singleton novo pede um Maré novo.** O Quickshell recarrega o QML
quando um arquivo muda, mas esse recarregamento pode não registrar um arquivo
novo com `pragma Singleton` (observação de uso; o código não anota isso).
Depois de criar um, reinicie
(`scripts/mare-start --restart`) ou teste com o `bin/dev-shot`, que sempre sobe
do zero. E lembre: um singleton só é carregado quando alguém o cita (veja o
`BatteryWatch` em `shell.qml`).

**Zona exclusiva com a interface fora de 100%.** Para uma janela ignorar o
espaço reservado da ilha (ficar por cima ou por trás dela), o protocolo pede a
zona exclusiva -1. Com `QT_SCALE_FACTOR`, o valor é multiplicado pela escala e
-1 virava 0: os painéis desciam e o fundo parava antes do alto. Use sempre o
par abaixo, como `Tide`, `Backdrop` e `SettingsWindow` fazem:

```qml
exclusionMode: ExclusionMode.Normal
exclusiveZone: Mare.ignoreZone
```

**Teclado depois de reiniciar o Maré.** Quando as camadas do Maré renascem, a
janela em uso fica sem o teclado até um clique. Por isso o `mare-start
--restart` devolve o foco à janela ativa duas vezes, pouco depois de subir. Se
você reiniciar o Maré de outro jeito (`qs kill` e `qs -p` à mão), isso não
acontece.

**Teclado nos painéis.** O painel pede o teclado ele mesmo: o `Tide` fica em
`WlrKeyboardFocus.Exclusive` enquanto um painel está aberto no seu monitor
(`tide.open && Mare.wantsKeyboard`), e os Ajustes, enquanto a folha está
aberta. Antes quem entregava era um `HyprlandFocusGrab`, mas o Hyprland dá o
foco a uma janela qualquer da lista do grab, e quando caía na ilha o que se
digitava não chegava a ninguém.

**Nada de geometria de tela no `Mare`.** O singleton é um só para todas as
telas; a `Bar` e o `Tide` são um por tela. Posição e largura da ilha e do
painel moram no `Monitor.qml`. Com isso no singleton, em telas de larguras
diferentes o painel abria com a posição da ilha da outra tela.

**O primeiro quadro do painel.** O conteúdo leva um instante para carregar, e
até lá a largura-alvo é 0. O `Tide` só desenha quando o conteúdo tem tamanho
(`sheet.loaded`) e nasce de uma gota pequena, não de um fio: numa máquina
lenta o fio ficava parado na tela.

**Comandos ao Hyprland.** A config é Lua, e o `dispatch` espera código Lua
(`hl.dsp...`), não o formato antigo. Do QML, use `Hypr.exec`, `Hypr.workspace`
e `Hypr.focusWindow` em vez de chamar `Hyprland.dispatch` direto.

**`shellPath` não sobe da pasta do shell.** `Quickshell.shellPath("../x")`
volta como caminho relativo. Para chegar à `<raiz>`, use `Settings.dir`.

### Microinterações

`MkBubble.qml` concentra o reflexo e a borda dos controles de vidro.
A bolha acompanha a área de trabalho ativa, marca a cópia e acende na
notificação. No volume, o trilho estica ao arrastar, o anel aceita rolagem
e os botões ajustam 5%. A mídia mostra o espectro da saída que o Maré já
usa para a onda da ilha, seguindo o mesmo ajuste de som. A captura revela
suas ações em sequência. A busca dá retorno ao digitar e ao mover a seleção.
O mês rola na direção escolhida. Em Tema, a cor da opção escolhida se espalha
pelo botão, e as chaves dos Ajustes se deformam ao pressionar.
Os efeitos decorativos seguem Reduzir movimento e Modo jogo.
