---
camada: "06 Shell Maré"
tags:
  - mk
  - maré
  - monitores
  - arquitetura
fontes:
  - "shell/mare/Monitor.qml"
  - "shell/mare/shell.qml"
  - "shell/mare/Mare.qml"
  - "shell/mare/README.md"
---

# Monitor por tela

`Monitor.qml` é o que existe uma vez **por tela**: o `shell.qml` cria um para cada item de `Quickshell.screens`, e ele monta o fundo, a ilha, o painel, os Ajustes, as boas-vindas e a janela de clique fora daquela tela.

## Para quê

Separar o que é da tela (geometria, janelas) do que é do shell (estado).

## Como funciona

- `shell.qml`: `Variants { model: Quickshell.screens; Monitor {} }`.
- Cada `Monitor` cria `Backdrop`, `Bar`, `Tide` e a `PanelWindow` `mare-outside`. A `SettingsWindow`, a `WelcomeWindow` e o `ScreenSaver` ficam num `LazyLoader`: só existem enquanto aparecem (e até terminarem de sumir). A janela de senha do polkit também (o agente fica sempre). Juntos, tiraram uns 20 MB da memória de uma tela.
- **O encaixe ilha ↔ painel é ligado aqui**, por propriedades:
  - `Bar.sheetW: tide.sheetW` (de que largura o painel precisa);
  - `Tide.islandX: bar.islandX` e `Tide.islandW: bar.islandW` (onde a ilha vai estar).
- **`here`**: verdadeiro se há uma tela só, ou se o painel aberto é desta tela (`Mare.at`). `Tide` e `SettingsWindow` recebem `active: here`, e a `Bar` recebe `here` (a ilha das outras telas segue em repouso: translúcida, com a onda).
- **`focused`**: verdadeiro se há uma tela só, ou se `Hyprland.focusedMonitor` é esta. A `WelcomeWindow` fica na tela em foco quando apareceu (`Welcome.screen`); a busca fica carregada nas telas `here || focused` (`Tide.warm`), para abrir rápido sem recarregar a cada troca de foco.
- **A política das telas** (issue 17, no trecho puro do `Mare.qml`, testada em `tests/js/Mare.test.mjs`):
  - o clique na ilha abre o painel na tela daquela ilha;
  - o atalho (IPC `toggle`, `settings`) age na tela em foco: o painel aberto nela fecha; aberto em outra tela, vem para esta;
  - trocar de painel (de dentro de um painel, um aviso por cima de outro) fica na mesma tela;
  - o foco ir para outra tela **não** leva o painel junto (antes levava: o painel pulava de tela quando o mouse passava);
  - a tela do painel desligada (hotplug): o painel fecha.
- A ilha e o fundo existem em todas as telas.

## Por quê assim

**Nada de geometria de tela no singleton `Mare`.** O singleton é um só para todas as telas; a `Bar` e o `Tide` são um por tela. Antes, a ilha publicava a posição no `Mare` e o painel lia de lá; com telas de larguras diferentes, o painel abria com a posição da ilha **da outra tela**. A correção foi tirar posição e largura do singleton e ligá-las no `Monitor.qml`. No `Mare` ficou só `originX` (o x do clique), que é do evento e não da tela. Decisão registrada em [[D08 Geometria por monitor]].

O que continua único, de propósito: a tela de bloqueio (uma `LockScreen` que dá uma `LockSurface` a cada tela), o diálogo de polkit e todos os singletons.

> [!warning] Não testado com duas telas físicas
> A correção foi conferida com uma segunda tela **virtual** (`MK_DEV_HEADLESS` no [[dev-shot]]), não com dois monitores de verdade.

## Onde está no código

`shell/mare/Monitor.qml` (98 linhas), `shell/mare/shell.qml`.

## Ligações

Depende de: [[Maré]], [[Monitores]]. Monta: [[Ilha]], [[Painel líquido (Tide)]], [[Ajustes]], [[Boas-vindas]], [[Clique fora e teclado exclusivo]].
