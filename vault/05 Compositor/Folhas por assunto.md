---
camada: "05 Compositor"
tags:
  - mk
  - hyprland
  - workspaces
  - folhas
fontes:
  - "config/hypr/mare/folhas.lua"
  - "shell/mare/Folhas.js"
  - "tests/config/folhas.test.lua"
  - "tests/js/Folhas.test.mjs"
---

# Folhas por assunto

As cinco primeiras folhas (workspaces) têm um assunto e ficam sempre na ilha, mesmo vazias: **α desenvolvimento, β infraestrutura, γ mídia, δ livre, ε personalizado**. Um app de um assunto abre sozinho na folha dele; o resto abre onde você está. Projetos de `~/Work` ficam da ζ em diante. Issue 24.

## Para quê

Cada folha vira um ambiente com a sua pilha de janelas: abrir o VS Code leva para a α, abrir um player de música leva para a γ, sem precisar arrastar janela nem lembrar onde cada coisa estava.

## Como funciona

- **`config/hypr/mare/folhas.lua`** é a fonte: a tabela das folhas, com as classes de janela de cada assunto (sem diferença de maiúsculas), padrões (`jetbrains-.+`) e títulos (os apps do Mk, que são janelas do Quickshell: MkEscrita na α, MkPorto na β, MkTunes e MkCorte na γ). Carregado pelo `hyprland.lua`, aplica sozinho as escolhas de fábrica:
  - `hl.workspace_rule({ workspace = "1".."5", persistent = true })`: as cinco ficam na ilha;
  - uma `hl.window_rule` por assunto (`folha-desenvolvimento`, `folha-infraestrutura`, `folha-midia`, `folha-personalizada`), mais uma por título;
  - a δ não puxa nada; a ε só puxa o que a pessoa escolher.
- **Os Ajustes** (página Janelas, grupo FOLHAS): "Folhas por assunto" (liga e desliga tudo) e "Ir junto com o app" (desligado, a janela vai para a folha dela e você fica onde está: `"N silent"`). O bloco **FOLHA ε** escolhe as classes da ε entre os apps abertos agora (chave oculta `workspaces.custom`).
- As escolhas não repetem a lista de classes: o `ajustes.lua` e o `eval` dos Ajustes só chamam `require("mare.folhas").aplicar({ ligado, junto, proprias })`, que redeclara as mesmas regras pelo nome (o Hyprland troca a regra de mesmo nome; desligar é redeclarar com `enabled = false`). De fábrica, nada é emitido.
- **Atenção:** uma folha com um app que pediu atenção (uma janela urgente, por exemplo um aviso de um app que está em outra folha) ganha um ponto de cobre embaixo da letra na ilha, até você ir até ela.
- **No Maré** (`Folhas.js`): os nomes; a ilha mostra no mínimo as cinco letras, e uma letra fica acesa só se a folha tem janela; o fundo de uma folha de assunto vazia mostra o assunto e o que vem para ela; a busca mostra "folha α · desenvolvimento"; um projeto novo vai para a primeira folha livre a partir da ζ.

## Por quê assim

- **Uma fonte para as classes**: a lista é longa e muda; duplicada no JavaScript, as duas sairiam do compasso. Os nomes, curtos, estão nos dois lados e um teste confere (`tests/config/folhas.test.lua`).
- **Regex literal**: uma classe vira texto literal (`code\-oss` não casa `codeXoss`), e `(?i)` ignora maiúsculas (`MPV` casa `mpv`). Conferido num Hyprland aninhado com janelas de classe escolhida.
- **`pcall(require, ...)`** no Lua gerado: um Hyprland com a configuração de antes (sem o módulo) não quebra o resto do `ajustes.lua`.

## Limites

- Apps de terminal (lazygit, lazydocker, nvim) não têm classe própria: abrem onde você está.
- O `qs ipc call mare set workspaces.custom '[...]'` não serve para listas (a linha de comando do Quickshell entrega o texto sem os colchetes); o painel grava a lista direto.

## Ligações

[[Regras de janela]], [[Projetos e workspaces]], [[Ilha]], [[Ajustes]].
