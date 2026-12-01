# Linha de base do Maré

O ponto de partida da evolução do Maré (issue #14): o que ele custa hoje, medido
de um jeito que dá para repetir. Toda mudança das etapas seguintes (#15 a #26)
compara contra estes números com as mesmas ferramentas. Uma técnica nova (shader,
serviço compartilhado, atualização seletiva) só entra como "mais rápida" se a
medição disser.

## Como medir

Tudo sem root, sem rede e sem dependência nova.

| O quê | Comando | Onde roda |
|---|---|---|
| Consumo em repouso | `bin/mare-baseline idle 60 > depois.json` (sem música tocando) | sessão de verdade |
| Comparar duas medições | `bin/mare-baseline compare antes.json depois.json` | qualquer lugar |
| Inventário do código | `bin/mare-baseline inventory` | qualquer lugar |
| Tempo de subida | `bin/dev-shot /tmp/x.png` (linha `tempos:`) | Hyprland aninhado |
| Tempo de quadro num cenário | `bin/mare-frames medir saida.json <comandos>` (os cenários abaixo) | Hyprland aninhado, tela virtual |
| Memória de um Maré recém-aberto | `bin/dev-shot` com `MK_DEV_WAIT=16` e um comando, e `MARE_PID=<qs do aninhado> bin/mare-baseline idle 8` durante a espera | Hyprland aninhado |

O `idle` mede o Maré (o `qs -p .../shell` mais antigo) e, à parte, o processo
do Hyprland, na mesma janela de tempo, e a ocupação da GPU (`"gpu"`, quando a
placa diz). A CPU dos subprocessos do Maré (o `cava`
da onda, um `nmcli` de vigia) sai em `children_cpu_pct`, separada da do `qs`;
a dos processos curtos que já terminaram (um script chamado a cada poucos
segundos) sai em `reaped_cpu_pct`.
Para o repouso valer: não mexer no computador durante a medição, nenhum painel
aberto, sem música tocando, as mesmas telas ligadas.

O `inventory` lê o código e lista superfícies Wayland, timers (com os que ficam
sempre ligados), processos, loaders, arquivos vigiados, singletons e scripts.
Ele muda com o código; não é guardado aqui, roda-se.

## Ambiente da primeira medição (2026-11-30)

- Ryzen 5 3600 (12 threads), 32 GB, Radeon RX 5600/5700 (Navi 10, amdgpu).
- Kernel 6.18.65-1-lts, Hyprland 0.57.2 (config Lua).
- Duas telas 1920×1080: HP E221 (DP-1, 75,58 Hz) e Dell P2319H (HDMI-A-1, 74,66 Hz), escala 1.
- Maré do `main` em `6f054d7` (com a correção de monitores de `1ff6fda`), `ui.scale` 0.85, ~28 min de sessão.

Amostras brutas em [`docs/baseline/`](baseline/).

## Números

### Sessão de verdade, 60 s em repouso

| | Maré (`qs`) | subprocessos do Maré | Hyprland |
|---|---:|---:|---:|
| CPU média | 0,27% | 0,60% (`cava`) | 0,80% |
| RSS | 568 MB (pico 583) | | 164 MB |
| PSS | 407 MB | | 116 MB |
| Memória privada | 368 MB | | |
| Threads | 62 | | |
| Subprocessos | 3 (`bash`, `cava`, `nmcli`) | | |
| Trocas de contexto | 41,5/s | | 116,8/s |

Repetida com 5 s e 10 s, a CPU do `qs` variou de 0,20% a 0,80% (amostras
curtas pegam os timers de 2 s do `Stats` e da ilha); vale a de 60 s.

### Hyprland aninhado (`bin/dev-shot`, janela escondida)

Subida, uma tela 1600×900, 5 repetições (todas iguais, resolução de 50 ms):
compositor de pé em 0,26 s, Maré de pé ("Configuration Loaded") em 0,68 s,
0,42 s depois do compositor.

Memória logo depois de subir:

| | uma tela 1600×900 | duas telas (+ `MK_DEV_HEADLESS=1920x1080`) |
|---|---:|---:|
| RSS | 463 MB (pico 487) | 555 MB (pico 567) |
| Memória privada | 244 MB | 331 MB |
| Threads | 47 | 68 |

### Tempo de quadro (`bin/mare-frames`, aninhado, tela virtual 1920×1080)

O custo de cada quadro (`sync + render` do Qt, sem a espera do vsync), o
intervalo entre quadros enquanto anima e os quadros que chegaram mais de 1,5
vez o intervalo típico depois do anterior. Resolução de 1 ms. Medido no
`main` em `e7a27ad`; amostras em `docs/baseline/2026-11-30-quadros-*.json`.

| Cenário | Comandos (`MK_DEV_WAIT`) | Quadros | Custo p50 / p95 / p99 / máx | Intervalo p50 / p95 | Atrasados |
|---|---|---:|---|---|---:|
| repouso | `state` (10 s) | 48 | 0 / 0 / 8 / 8 ms | 16 / 24 ms | 1 |
| abrir e fechar painéis | calendário, notificações e controles, abrir e fechar (0,8 s) | 451 | 0 / 0 / 1 / 7 ms | 16 / 16 ms | 5 |
| trocar de painel | `toggleAt` calendário → volume → notificações → … (0,8 s) | 288 | 0 / 0 / 1 / 6 ms | 16 / 16 ms | 5 |
| busca | abrir, digitar "papel parede", apagar, "configuracoes", Esc (0,6 s) | 244 | 0 / 0 / 1 / 6 ms | 16 / 16 ms | 3 |
| onda (música) | `state` com som numa saída virtual (10 s) | 897 | 0 / 0 / 0 / 7 ms | 33 / 33 ms | 0 |
| troca de papel de parede, maré | 4 × `ipc wallpaper set` (1,6 s) | 344 | 0 / 0 / 0 / 8 ms | 16 / 21 ms | 13 |
| troca de papel de parede, tinta e folha (01/12) | 4 × `ipc wallpaper set` (1,6 s), com música | 1598 e 1416 | 0 / 0 / 0 / 8 ms | 16–32 / 33 ms | iguais à maré medida junto (1447 quadros, máx 7 ms) |
| troca de papel de parede, suave | o mesmo, esmaecendo | 252 | 0 / 0 / 0 / 8 ms | 16 / 26 ms | 12 |

Nenhum quadro passou de 8 ms. Os poucos acima de 1 ms são o primeiro quadro
de uma janela que acaba de aparecer. Na troca de papel de parede, os
atrasados (uns 3 por troca) são o começo de cada troca, quando a imagem nova
termina de decodificar; a maré (shader) custa o mesmo que esmaecer. A onda desenha a 30 quadros por segundo
(o ritmo do `cava`), sem atraso. É o aninhado numa máquina rápida: os números
servem para comparar antes e depois com o mesmo roteiro, não como a sessão de
verdade nem como outra máquina.

### Código (`bin/mare-baseline inventory`)

Na primeira medição: 73 arquivos QML (19,4 mil linhas), 10 de JavaScript
(3,9 mil), 25 scripts; 55 timers, 8 deles sempre ligados quando o arquivo
está carregado; 69 `Process`, 4 `Loader`, 11 `FileView`, 24 singletons.

Depois das etapas #15 a #26 e da revisão (30/11/2026): 77 arquivos QML
(20,7 mil linhas), 16 de JavaScript (4,8 mil), 26 scripts; 60 timers, 9
sempre ligados quando o arquivo está carregado (o novo é o segundo do
`Stats`, de 30 s, que substituiu o processo por leitura); 72 `Process`,
6 `Loader` e 4 `LazyLoader`, 21 `FileView`, 26 singletons. As 8 superfícies
Wayland são as mesmas (`mare-backdrop`, `mare-island`, `mare-outside`,
`mare-tide`, `mare-settings`, `mare-polkit`, `mare-saver`, `mare-welcome`),
mais o bloqueio de sessão. Rode o `inventory` para os números de agora.

## O que os números já mostram

- **O `cava` é o maior custo em repouso.** Gasta mais CPU (0,60%) do que o
  próprio Maré (0,27%), rodando o tempo todo, inclusive sem som. É o primeiro
  alvo da #20 ("parar visualizações quando invisíveis ou sem áudio").
  *Feito:* desde a #20 o `cava` só roda com algum programa tocando (e 4 s
  depois); no aninhado, em silêncio, não há `cava` nenhum.
- **Memória: cada tela custa ~87 MB privados.** Um Maré recém-aberto usa
  244 MB com uma tela e 331 MB com duas (um `Monitor` a mais, com `Backdrop`,
  `Bar`, `Tide`, `SettingsWindow`, `WelcomeWindow`). Na sessão, depois de
  ~28 min, eram 368 MB: o crescimento com o uso (painéis já abertos, imagens
  em cache) é de ~37 MB. O custo por tela é o alvo natural da #17 (estado por
  monitor) e da #18: superfícies que só existem na tela em foco.
- **Timers sempre ligados:** `Display` (60 s), `Vpn` (60 s), `Weather` (30 min),
  `Stats` (2 s), `LockSurface` (1 s, só existe com a tela bloqueada) e três
  em páginas dos Ajustes (DNS, Controle, VPN), que só vivem com a página
  aberta. O de 2 s do `Stats` é o que acorda o Maré em repouso; é o alvo da #19.
- **Processos curtos não apareciam.** O `Stats` rodava o `shell/mare/scripts/mare-stats`
  a cada 2 s (bash, quatro awk, cat e df: 240 processos por minuto, 14 ms de
  CPU cada), uns **0,7% de um núcleo**, mais que o `cava` e que o próprio
  Maré. O `idle` não via esse custo, porque são processos curtos demais para
  pegar vivos; desde a #19 ele soma a CPU dos filhos já encerrados
  (`reaped_cpu_pct`, de `cutime`+`cstime`), e na sessão deu 0,70%, batendo com
  a conta. *Feito:* desde a #19 o `Stats` lê o `/proc` direto e o script roda
  uma vez por minuto (no aninhado, 13 chamadas em 21 s viraram 1).
- **Com música, a onda custa caro:** com o MkTunes tocando, o `qs` foi a
  ~12% de CPU (315 trocas de contexto/s), contra 0,27% em repouso. No
  aninhado (duas telas, uma de 1920×1080 que desenha de verdade, sinal de
  teste tocando numa saída virtual, sem som nas caixas), 15 s:

  | Variante | CPU do `qs` |
  |---|---:|
  | onda desligada (`island.sound` falso) | 0,13% |
  | níveis calculados, curva parada (reta) | 1,27% |
  | curva calculada, desenho parado | 2,60% |
  | como está (`CurveRenderer`, 84 retas, 3 caminhos) | 6,1–6,3% |
  | o mesmo no renderizador geométrico (sem antialiasing) | 4,27% |
  | 27 cúbicas em vez de 84 retas | 6,7–6,8% |
  | as mesmas retas num `PathSvg` | 7,1% |
  | forma calculada uma vez por quadro para todas as telas | 6,2–6,3% |
  | só o preenchimento / só os traços | 5,5% / 5,8% |

  O peso é a geometria do `Shape` mudar 30 vezes por segundo (um custo fixo
  por mudança, não pelo tamanho do caminho), não o JavaScript. Mexer nas
  contas ou no formato do caminho não ajuda. Painel aberto já sai barato
  (0,6%: a curva vira uma reta parada).
  *Feito:* desde a #20 a onda é um shader (`shell/mare/shaders/wave.frag`)
  que recebe as 28 faixas e o contraste do quadro e desenha o preenchimento,
  o rastro e a linha com antialiasing. Mesmo protocolo: **2,5–2,7%** (de
  6,1–6,3%), 0,6% com painel aberto, 0,2% em silêncio; a borda reta em
  silêncio sai igual à de antes (diferença de até 3 tons em 255 na junção
  com o canto). Os ~2,5% que sobram são o `feed` a 30 quadros e o próprio
  quadro das duas telas. A GPU não foi medida.

## Metas de regressão

Valem para as etapas #15 a #26, medidas com o mesmo protocolo e o mesmo
hardware (ou um novo ponto de partida anotado aqui, se a máquina mudar):

| Métrica | Hoje | Limite |
|---|---:|---:|
| CPU do `qs` em repouso (60 s, duas telas) | 0,27% | ≤ 0,5% |
| CPU dos subprocessos em repouso | 0,60% (antes da #20) | ~0 sem som (sem `cava`) |
| CPU dos processos curtos (`reaped_cpu_pct`) | 0,70% (antes da #19) | ≤ 0,1% |
| Memória privada ao subir (aninhado, uma tela) | 244 MB (246–255 depois da #26) | ≤ +10% (268 MB) |
| Memória privada ao subir (aninhado, duas telas) | 331 MB (330–333 depois da #26) | ≤ +10% (364 MB) |
| Maré de pé depois do compositor (aninhado) | 0,42 s | ≤ 0,55 s |
| Subprocessos em repouso | 3 | ≤ 3 |
| Timers sempre ligados abaixo de 1 s | 0 | 0 |
| Tempo de quadro p99 nos cenários (aninhado) | ≤ 8 ms | ≤ 8 ms |
| Quadros acima de 8 ms nos cenários | 0 | 0 |

Para conferir sem ler a tabela: `bin/mare-baseline check <idle.json> [MB]`
(CPU, processos curtos, subprocessos e, com o limite, a memória privada) e
`bin/mare-frames conferir <resumo.json>` (p99 e quadros acima de 8 ms). Os
dois saem com 1 quando alguma meta é passada.

Uma etapa que passe de um limite diz por quê no PR (e se o ganho compensa), ou
volta. A comparação depois das etapas #14 a #25 está em
[`evolucao-mare.md`](evolucao-mare.md): a memória com uma tela ficou no
limite, e a próxima coisa que crescer o Maré precisa de medida antes.

## Limitações (o que esta linha de base ainda não tem)

- **Tempo de quadro na sessão de verdade:** o roteiro existe
  (`bin/mare-frames sessao 60`: reinicia o Maré com o registro do Qt, você usa
  normalmente, ele volta ao normal e resume), mas ainda não há números: quem
  roda é a pessoa, na sessão dela.
- **GPU:** o `idle` amostra a ocupação da placa (`gpu_busy_percent`, a cada
  0,5 s) e a memória de vídeo, em `"gpu"`; só placas que dizem a ocupação
  (amdgpu). Na sessão, em repouso: 0,0% de média e 744 MB de memória de
  vídeo. É a placa inteira (o Hyprland, os apps), não só o Maré.
- **Latência de abrir painel (do atalho ao primeiro quadro):** sem medição;
  os cenários acima medem os quadros, não o tempo até o primeiro.
- **Capturas de referência** (escalas, monitor vertical, fullscreen, jogo,
  movimento reduzido): o `dev-shot` já cria a tela virtual vertical
  (`MK_DEV_HEADLESS`), mas a captura só sai com a janela visível. Nenhuma
  captura entrou aqui, e nenhuma deve ter dados pessoais (use um `HOME`
  limpo, como o `dev-shot` já faz com a cópia do shell).
- Uma máquina só. Outras classes de hardware (notebook com Intel, NVIDIA)
  pedem seu próprio ponto de partida.
