---
camada: "06 Shell Maré"
tags:
  - mk
  - maré
  - busca
  - launcher
fontes:
  - "tests/js/Calc.test.mjs"
  - "tests/js/Search.test.mjs"
  - "shell/mare/Search.js"
  - "shell/mare/LauncherPanel.qml"
  - "shell/mare/Calc.js"
  - "shell/mare/Tide.qml"
  - "config/hypr/mare/binds.lua"
---

# Busca e calculadora

A busca é o launcher do Mk: um toque no `Super` abre um campo que procura, numa lista só, comandos do projeto, painéis do Maré, projetos de `~/Work`, aplicativos e ajustes. Uma conta digitada ali mostra o resultado na primeira linha.

## Para quê

Um ponto de entrada só para "abrir alguma coisa", sem precisar lembrar se é um app, um painel ou um projeto.

## Como funciona

Cada fonte é um **provedor** (issue 23; contrato no cabeçalho do `Search.js`): `id`, `items(texto)`, peso, limite por busca, se aparece com a busca vazia (`idle`) e se vai antes do resto (`first`, a conta). Um provedor que falha fica de fora sem derrubar a busca. A tela (`LauncherPanel.qml`) só desenha o que o `Search.gather` devolve; um provedor novo é mais uma linha na lista `providers`.

Fontes, nesta ordem (com a busca vazia, as quatro primeiras depois da conta):

0. **Conta** (`first`): veja abaixo.
1. **Comandos do projeto**: `lazygit`, `lazydocker`, `terminal`, no projeto em foco (ou em `~`).
2. **Painéis do Maré que não têm botão na ilha**: ajustes, capturar a tela, papel de parede, área de transferência, emoji, sistema, tela, rede, bluetooth, sessão, boas-vindas.
3. **Projetos**: os repositórios de `~/Work`; Enter vai ao workspace dele ou abre num novo.
4. **Aplicativos**: `DesktopEntries.applications`, menos os `noDisplay`.
5. **Folhas** (só com texto): "mídia", "folha γ" levam à folha do assunto ([[Folhas por assunto]]).
6. **Papéis de parede** (só com texto; no máximo 3): o nome do arquivo ("duna") troca a imagem.
7. **Extensões** ligadas ([[Extensões]]): os itens de busca delas e os painéis.
8. **Ajustes** (só com texto; peso 0,85, no máximo 3): as páginas dos Ajustes, cada ajuste que aparece agora e os atalhos, a mesma lista da busca dos Ajustes (`SettingsSchema.entries`). Enter abre os Ajustes na página e a linha pisca (`Mare.settingsFlash`).

- 7 linhas visíveis; `↑/↓` escolhe, `Enter` abre, `Esc` fecha.
- **Ação alternativa** (issue 23): `Shift + Enter` (ou Shift + clique) faz a segunda ação do item, quando ele tem, e a linha escolhida mostra qual no lugar do detalhe ("⇧↵ …"). Uma folha: levar a janela em foco para lá. Um projeto: abrir o lazygit nele. Nenhuma apaga nada; uma ação que apague vai pedir confirmação.
- **Sem acento e sem caixa**: "area" acha "Área de transferência", "configuracoes" acha "Configurações".
- **Cada palavra precisa casar** em algum lugar (título, detalhe ou palavras-chave): "papel parede" acha "papel de parede". A nota é a média das palavras.
- A pontuação favorece, nesta ordem: o texto inteiro igual ao título, igual, prefixo, início de palavra, trecho, letras na ordem. O detalhe e as palavras-chave valem metade do título, e neles letras salteadas não contam (antes, "onda" achava "o passeio pelo Mk, de novo"). Empate fica na ordem das fontes.
- **Histórico, opcional** (Ajustes › Ilha › Lembrar o que eu abro, desligado de fábrica): o que você abre ganha até 18 pontos (cresce com as vezes, cai pela metade a cada 14 dias), o suficiente para subir entre os parecidos sem passar um nome exato; com a busca vazia, os três últimos vêm primeiro. Fica em `busca.json` no estado do Quickshell, só nesta máquina; desligar apaga, e os Ajustes têm um botão para apagar (`History.qml`).
- O texto dobrado de cada item é guardado (`WeakMap`): ~0,1 ms por tecla com 330 itens no node, contra ~0,5 ms dobrando tudo a cada tecla.
- **Calculadora** (`Calc.js`): se o texto é uma conta, a primeira linha vira `= resultado` e Enter copia (`wl-copy`). Aceita números com vírgula ou ponto, `+ - * x / ^ %`, parênteses, `raiz`/`sqrt` e `pi`. Exemplos do próprio arquivo: `12,5 * 3`, `2^10`, `(1200 - 15%) / 4`, `raiz(81)`.
  - **Só responde quando o texto é claramente uma conta**; na dúvida, `null`. As regras estão no cabeçalho do `Calc.js`: a potência prende mais que o sinal e associa à direita (`-2^2` = −4, `2^3^2` = 2^9); espaços valem só entre um termo e outro e nunca juntam nada (`1 2 + 3` não é conta); zero à esquerda (`007`) não é número de conta; o texto precisa fazer alguma operação (`42`, `-5` e `pi` não são conta; `15%` é); uma data inteira (`2024-11-15`, `15/11/2024`) e um hexadecimal (`0x10`) não são conta; resultado que não é número finito (`1/0`) é `null`.
  - Limite conhecido: `1.000 + 500` dá 501, porque o ponto é lido como decimal.
- Abre por `Super` (um toque) ou `Super + Espaço`, e pela marca "Mk" na ilha.

## Por quê assim

- **Analisador próprio, sem `eval`**: o texto vem de um campo de busca; avaliá-lo como JavaScript executaria o que a pessoa digitasse. O `Calc.js` devolve `null` quando o texto não é uma conta.
- **Sempre carregada**: a busca fica num `Loader` à parte no `Tide`, num canto de 1 px. Criá-la a cada abertura (lista de apps, ícones, textos) levava cerca de um segundo numa VM sem aceleração ([[Painel líquido (Tide)]]).
- **Só mexe no que mudou ao abrir**: limpar o texto e trocar a lista de projetos refazia as linhas a cada abertura, que é o que pesa numa máquina lenta; a lista de projetos só é trocada se mudou.
- **Toque no Super**: bind de soltar a tecla, que não dispara se outra tecla foi apertada junto ([[Atalhos]]).
- **Tudo numa lista**: painéis sem botão na ilha (sistema, rede, Bluetooth, sessão) continuam alcançáveis sem um atalho próprio.

## Onde está no código

`shell/mare/LauncherPanel.qml` (os provedores), `shell/mare/Search.js` (a nota, a ordem e o contrato de provedor), `shell/mare/Calc.js`, `SettingsSchema.entries`, o `Loader` `kept` em `Tide.qml`.

## Ligações

Depende de: [[Painel líquido (Tide)]], [[Projetos e workspaces]], [[Atalhos]]. Abre: [[Painéis]], [[Ajustes]], [[Boas-vindas]], [[Emoji]].
