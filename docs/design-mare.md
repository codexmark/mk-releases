# O sistema de design do Maré

Os tokens e os componentes da direção Folha (issue 15). Um painel novo usa o
que está aqui. Um valor solto (uma cor, um tamanho, um raio) não passa no
`tests/qml/tokens.test.sh`.

## Marca e contexto

- **Marca (nunca muda):** o cobre `#ce5e32` (`Theme.copper`), o texto em osso
  (`text`, `textSoft`, `textDim`, `textFaint`), as linhas finas (`hairline`,
  `line`, `wash`), as letras gregas, a ilha e a folha.
- **Contexto:** as superfícies `ground`, `surfaceLow`, `surface` e `raised`.
  Pegam um pouco do tom do papel de parede no modo "sutil" (`Chroma.js`, issue
  21) e não mudam de luminosidade.

## Cores

| Token | Para quê |
|---|---|
| `ground` → `raised` | do fundo à superfície mais elevada (contexto) |
| `text`, `textSoft`, `textDim`, `textFaint`, `textGhost` | do texto principal ao que existe mas não está em jogo (dia de outro mês, container parado) |
| `hairline`, `line`, `wash` | a linha fina, a linha e a lavagem de hover |
| `copper` | o único destaque: seleção, foco, o que está ligado |
| `alert` | o que pede atenção (uso alto no Sistema, aviso crítico) |
| `error` | o que deu errado (senha recusada) |
| `night` | a luz noturna (âmbar, a cor do filtro) |
| `boneA(a)`, `copperA(a)`, `groundA(a)` | osso, cobre e fundo com transparência, para desenho (Canvas) e camadas |

Fora disso, nenhuma cor. Estados não ganham cor nova: o foco é cobre, o
hover é `raised`/`wash`, o desabilitado é o mesmo componente a 40%.

## Tipo

Três famílias: `Theme.serif` (Fraunces, títulos e frases), `Theme.sans` (Space
Grotesk, texto), `Theme.mono` (Space Mono, rótulos, números e ícones). Os
rótulos são mono em maiúsculas com `Theme.labelSpacing`.

| Token | px | Uso |
|---|---:|---|
| `fsTiny` | 8 | uma marca mínima num item |
| `fsLabel` | 9 | rótulos mono em maiúsculas |
| `fsMeta` | 10 | metadados, legendas |
| `fsSmall` | 11 | texto secundário, itens da ilha |
| `fsBody` | 12 | texto corrido dos painéis, botões |
| `fsText` | 13 | linhas de lista, nomes |
| `fsLead` | 14 | destaque de uma linha, campos |
| `fsGlyph` | 15 | as letras gregas da ilha |
| `fsTitle` | 16 | títulos de bloco |
| `fsSubtitle` | 17 | subtítulos |
| `fsHeading` | 18 | |
| `fsPanel` | 19 | o título de cada painel (`PanelHeader`) |
| `fsDisplay` | 20 | frases e títulos grandes em serifa |
| `fsAction` | 22 | os ícones das ações de sessão |
| `fsHero` | 24 | |
| `fsEmoji` | 26 | emoji |
| `fsIcon` | 30 | ícone grande (a nota da mídia) |
| `fsBig` | 40 | um número grande (a bateria) |
| `fsJumbo` | 44 | o maior número (o dia, a escala) |

A escala cobre todos os tamanhos que o Maré usa. Na migração, só um valor
mudou (21 → 20, uma frase da página Impressoras). A tela de bloqueio
multiplica os tamanhos pela escala dela (`* root.s`) e o descanso de tela
pelo tamanho da tela, e por isso ficam fora da regra do número solto. O
teste pega o número sozinho na linha e também no meio dela (um ternário, um
`Rectangle` numa linha só).

## Raios e espaço

| Token | px | Uso |
|---|---:|---|
| `radiusSmall` | 2 | o canto padrão: placas, botões, campos |
| `radius` | 3 | |
| `radiusMid` | 4 | |
| `radiusLarge` | 6 | a bolinha do controle deslizante |
| `radiusRound` | 8 | a bolinha da chave |
| `radiusPill` | 10 | pílula (o Qt limita o raio à metade da altura) |

O espaçamento dos layouts (`spacing`, `rowSpacing`, `columnSpacing`) usa a
escala: `spaceHair` 2, `spaceXs` 4, `spaceSm` 6, `spaceMd` 8, `space` 10,
`spaceLg` 12, `spaceXl` 14, `space2xl` 16 (178 lugares migrados, mesmos
valores). Ficam como número, de propósito: `0`; `3` e `5`, o espaço entre um
título e o subtítulo dele; e os poucos espaços largos de uma tela só (18, 24,
26, 28, e um 9 nas boas-vindas). O `tokens.test.sh` reprova um valor da escala
escrito como número.

## Movimento

`Motion.qml`: as durações (`fast`, `base`, `slow`, `enter`, `exit`, `spatial`,
`content`) e as curvas, multiplicadas pela velocidade dos Ajustes, e os
perfis `reduced` e `decorative` (issue 15; veja o README do shell). Um enfeite
que se mexe sozinho só roda com `Motion.decorative`, e o
`tests/qml/movimento.test.sh` confere.

**Exceção registrada:** a tela de bloqueio usa durações próprias (o tremor da
senha errada, o ponteiro do relógio, o piscar do cursor, que já segue
`Motion.decorative`). Ela roda na superfície de bloqueio, com tempos
pensados para ela.

## Componentes

| Componente | Usos | Contrato | Estados |
|---|---:|---|---|
| `PillButton` | 22 | `text`, `primary`, `selected`; `clicked()` | hover (`raised`), pressionado (`surfaceLow`), foco do teclado (borda cobre; Enter e Espaço clicam), selecionado (cobre), desabilitado (40%, sem clique) |
| `MkToggle` | 8 | `checked`; `toggled(novo)` | ligado (cobre), foco (anel), Espaço e Enter trocam, desabilitado |
| `MkSlider` | 2 | `from`, `to`, `step`, `value`, `label`; `moved(novo)` | arrastar, foco (bolinha cobre), setas andam um passo, desabilitado |
| `MkField` | 4 | `text`, `placeholder`, `error`, `password` (com `reveal`), `size`; `accepted()` (Enter), `edited()` | o exemplo apagado enquanto vazio, foco (a linha acende; cursor cobre), erro (linha na cor `error`), senha. A raiz é um `FocusScope`: `forceActiveFocus()` e `activeFocus` valem nele |
| `MkEmpty` | 3 | `text`, `hint` (opcional) | a frase do vazio em sans apagada; a dica do que fazer em mono, mais apagada. O Bluetooth usa as explicações dele em serifa itálica (`Hint`, `Detail`): é mais que um vazio, e fica como está |
| `PanelHeader` | 8 | `index`, `title`, `meta` | — |
| `IslandItem` | 1 (na ilha) | `icon`, `text`, `panel`, `plate`, `dot`, `reserve` | hover, placa do item ativo |
| `Sparkline` | 3 | `values`, `color`, `normalize` | — |

Os campos de busca dos painéis (a busca da ilha, em serifa grande; a área de
transferência e o emoji, numa linha com ícone) são diferentes de propósito e
ficam com o desenho deles; o campo sublinhado, que se repetia nos Ajustes,
na rede e na galeria, é o `MkField`.

Os Ajustes usavam cópias próprias da chave e do controle deslizante, e por
isso não respondiam ao Tab. Agora usam o `MkToggle` e o `MkSlider`, e o
`tokens.test.sh` não deixa voltar a ter cópia.

## Para os apps do Mk

Os apps (`apps/*/qml/Theme.qml`) têm uma cópia dos tokens da marca, porque
cada app é uma pasta que se basta e roda num processo próprio, sem importar o
shell. As superfícies podem seguir o contrato `$XDG_STATE_HOME/mk/paleta.json`
(o MkTunes segue; veja `shell/mare/Chroma.js`). O terminal do Mk também:
o Maré grava `~/.config/mk/ghostty-paleta` com o fundo no mesmo tom, e o
Ghostty o inclui e relê ao vivo.
