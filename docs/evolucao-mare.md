# Evolução do Maré (#14 a #26): rastreabilidade e resultados

O fechamento da sequência de aprimoramentos do Maré (issue 26): o que cada
issue pediu, o que entrou (commit), como foi testado e o que ficou de fora.
Números comparados com a [linha de base](baseline-mare.md), com o mesmo
protocolo e a mesma máquina. **Este documento não é o lançamento:** a versão
só vai para os Mk instalados pelo `bin/mk-release`, depois de revisão.

Legenda dos testes: **auto** = `tests/run` (unidade, node, Lua, estáticos);
**aninhado** = Hyprland aninhado com `bin/dev-shot` (tela virtual que desenha);
**sessão** = a sessão de verdade desta máquina. Hardware: uma máquina só
(Ryzen 5 3600, Radeon RX 5600/5700, duas telas 1080p). **Intel, NVIDIA,
notebook e VM não foram testados nesta rodada.**

## Matriz

| Issue | Requisito | Commit | Teste | Resultado |
|---|---|---|---|---|
| #14 | linha de base de memória, CPU, subida | a2dce3a | auto (`mare-baseline`), sessão, aninhado | números em `baseline-mare.md` |
| #14 | processos curtos entram na CPU | 0783502 | auto, sessão | `reaped_cpu_pct` (0,70% antes da #19) |
| #14 | tempo de quadro p50/p95/p99 | 2e287ef | auto (`mare-frames`), aninhado | 7 cenários, nenhum quadro acima de 8 ms |
| #14 | GPU | 8482862 | auto, sessão | `"gpu"` no `idle` (amdgpu) |
| #15 | perfis de movimento (normal, reduzido, sem) | e7a27ad | auto (guarda de loops), aninhado | jogo com música: 2,5% → 0,07% de CPU |
| #16 | validação única (painel, IPC, leitura) | 0b72a1b | auto | `check` para tudo |
| #16 | caminhos estranhos não quebram comandos | 5da3f4e | auto (sh de verdade) | espaço, aspa, `#`, `$()` |
| #16 | `ajustes.json` quebrado não derruba o que valia | 8691871 | auto, aninhado | |
| #16 | registro declarativo das páginas | 2fb4d81 | auto, aninhado | página e arquivo num lugar só |
| #17 | painel fica na tela onde abriu; atalho age na tela em foco; hotplug fecha | 58cfb01 | auto (política pura), aninhado (6 cenários) | |
| #17 | boas-vindas na tela onde apareceram | 7b47c01 | auto, aninhado | |
| #18 | primitiva de geometria para ilha, painel e transitórios | 85d7fda | auto (geometria), aninhado (pixel a pixel) | desenho igual; CPU igual |
| #19 | Stats sem processo | 0783502 | auto (equivalência com o script), aninhado | 240 processos/min → 1/min |
| #19 | GPU na telemetria e no painel Sistema | 8482862 | auto, aninhado | |
| #20 | `cava` só com som | 6d60d0d | auto, aninhado | sem `cava` em silêncio |
| #20 | um `cava` por Maré | d6d39c0 | auto | |
| #20 | onda na GPU | 3a0c19f | auto, aninhado (`mare-baseline`) | 6,1–6,3% → 2,5–2,7% de CPU com música |
| #20 | onda só existe com som | d3c605a | auto, aninhado | −9 MB por tela em silêncio |
| #20 | capa inválida mostra a nota | d408797 | auto | |
| #21 | superfícies pegam pouco do papel de parede; marca fica | 36118cb | auto (contraste em 8 fontes), aninhado | 3–5 tons por canal; contrato `paleta.json` v1 lido pelo MkTunes |
| #22 | troca de papel de parede "maré", fallback suave | 0692372 | auto, aninhado (`mare-frames`) | custo igual ao esmaecer |
| #23 | motor de busca: acento, palavras, provedores, ajustes | b0193db | auto (36 casos), aninhado | ~0,1 ms por tecla (node) |
| #23 | provedores de folhas e papéis de parede | 5dee777 | aninhado | |
| #24 | folhas α–ε por assunto, cada app na folha dele | a96fc80 | auto (Lua e node), aninhado com janelas de classe escolhida | |
| #25 | extensões locais versionadas, opt-in, sessão segura | 2760ab9 | auto, aninhado (exemplos e 3 quebradas) | |
| #14 | tempo de quadro na sessão de verdade | fd063df | auto, sessão | `mare-frames sessao` |
| #15 | tokens de espaçamento, `MkField`, `MkEmpty` | 6b1c124, b30b49e, f24f303 | auto (`tokens.test.sh`), aninhado | catálogo em `design-mare.md` |
| #16 | edição por fora não leva a mudança por gravar | 6a49b30 | auto | |
| #21 | o terminal do Mk segue o tom | a9a5b16 | auto, sessão | só o Ghostty do Mk recarrega |
| #22 | a cor troca no fim da maré; papel de parede por tela; busca na galeria | 1bc145a, 4797811, fd48b30 | auto, aninhado (duas telas) | |
| #23 | histórico opcional; ações com Shift + Enter | d20cac0, c4e160f | auto, aninhado | desligado de fábrica |
| #24 | a folha que pede atenção ganha um ponto | 6927ad8 | auto, aninhado | |
| #25 | registro dos painéis num lugar só | b59ef2d | auto | `Panels.js` |
| #26 | Ajustes, boas-vindas, descanso e senha só existem quando aparecem | 7bf4697, 78f4ba1 | aninhado (3 repetições) | |
| todas | revisão adversarial (3 revisores independentes), 5 lotes | c89be0a, d44151e, de39bf8, 0b53a66, 76350bc | auto, aninhado | veja "Revisão adversarial" |
| #26 | memória dentro do orçamento | d3c605a | aninhado (3 repetições) | veja abaixo |

## Métricas: primeira medição × agora

Mesmo protocolo da [linha de base](baseline-mare.md). Aninhado, 12 s
assentando, três repetições (a memória varia uns ±7 MB de uma subida para
outra).

| Métrica | Linha de base | Agora | Limite | |
|---|---:|---:|---:|---|
| Memória privada ao subir, uma tela | 244 MB | 256–269 MB | 268 MB | **no limite** (média ~263) |
| Memória privada ao subir, duas telas | 331 MB | 342–355 MB | 364 MB | dentro |
| Maré de pé depois do compositor | 0,42 s | 0,42 s | 0,55 s | igual |
| CPU do `qs` em repouso (aninhado, uma tela) | — | 0,12% | ≤ 0,5% | dentro |
| CPU dos subprocessos em repouso | 0,60% (`cava`) | 0 (sem `cava` em silêncio) | ~0 | dentro |
| CPU dos processos curtos (`reaped_cpu_pct`) | 0,70% | ~0 (o script roda 1 vez/min) | ≤ 0,1% | dentro |
| Onda com música (aninhado, duas telas) | 6,1–6,3% | 2,5–2,7% | — | −60% |
| Tempo de quadro p99 nos cenários | — | ≤ 8 ms, nenhum acima | ≤ 8 ms | dentro |
| Uso repetido (72 aberturas e trocas) | — | a memória não cresceu | sem vazamento | dentro |

**Depois do lançamento** (catálogo de design, player MPRIS, histórico da
busca, Ghostty, a cor junto com a imagem): uma tela 266–272 MB, média ~269,
em cima do limite de 268. A diferença para antes (~4 MB) está dentro do ruído
da medição e nenhuma mudança dessa rodada pesa sozinha; mas o orçamento
acabou: a próxima coisa que entrar no Maré tem de vir com uma economia
medida do mesmo tamanho.

**Espaço aberto** (issue 26): os Ajustes (1300 linhas de QML) e as
boas-vindas existiam sempre, uma janela de cada por tela, mesmo fechados.
Agora só existem abertos (um `LazyLoader` no `Monitor.qml`). Uma tela voltou
para 262–265 MB (abaixo do limite) e duas ficaram em 347–359 MB. Os Ajustes
aparecem em menos de 150 ms depois de pedidos.

**Mais espaço:** o descanso de tela (uma janela por tela) e a janela de
senha do polkit também existiam sempre. Agora só existem enquanto aparecem (o
agente de polkit continua registrado). Medido no aninhado: **uma tela 246–255
MB e duas telas 330–333 MB**, de volta aos números da primeira linha de base
(244 e 331), com todas as funções novas.

**O que pesa na memória:** a subida de ~244 para ~263 MB com uma tela vem
de várias partes pequenas (cada uma abaixo do ruído da medição); a maior,
medida sozinha, era a onda em shader (~9 MB por tela), que agora só existe
com som. Ficou perto do limite: a próxima coisa que crescer o Maré precisa
de medida antes de entrar.

## Jornadas

| Jornada | Como | Resultado |
|---|---|---|
| abrir, trocar e fechar painéis | aninhado, `mare-frames` | sem quadro acima de 8 ms |
| busca: acento, palavras, ajuste, conta, extensão | aninhado (digitando de verdade) | |
| duas telas: foco, atalho, hotplug | aninhado (tela virtual) | |
| folhas: apps de cada assunto | aninhado (janelas GTK com a classe escolhida) | |
| troca de papel de parede e cores | aninhado | |
| modo jogo e movimento reduzido | aninhado, `mare-baseline` | onda e `cava` param |
| extensões: ligar, quebrada, incompatível, sessão segura | aninhado | |
| configuração inválida (`ajustes.json` quebrado, IPC recusado) | auto, aninhado | |
| **não feitas nesta rodada** | | instalação pela ISO, primeiro login real, atualização de uma versão anterior pelo `mk-update`, lock/PAM e polkit de verdade, dois monitores físicos, Intel/NVIDIA/VM |

## Dependências e licenças

- Nenhuma dependência nova em tempo de execução. Os shaders usam o
  `ShaderEffect` do Qt Quick (já instalado); o `.qsb` compilado vai no
  repositório. O `qt6-shadertools` (o `qsb`) só é preciso para recompilar um
  shader (desenvolvimento).
- O `matugen` (a cor do papel de parede) já era usado.
- Nenhum código, asset ou layout de terceiros: shaders, primitivas, motor de
  busca e extensões são originais. O Caelestia foi só referência de
  engenharia.

## Notas da versão (rascunho para o lançamento)

**Novidades do Maré**

- **Folhas por assunto:** α desenvolvimento, β infraestrutura, γ mídia, δ
  livre e ε personalizado ficam sempre na ilha, e cada app abre na folha
  dele (o VS Code na α, um player na γ). Projetos de `~/Work` vão da ζ em
  diante. Ajustes › Janelas › Folhas por assunto desliga; lá também se
  escolhe o que vai para a ε.
- **Busca melhor:** sem acento ("area" acha "Área de transferência"),
  palavras soltas ("papel parede"), acha cada ajuste e atalho, as folhas e os
  papéis de parede pelo nome.
- **Cores do papel de parede, de leve:** as superfícies pegam um pouco do tom
  da imagem; o cobre e o texto não mudam. Ajustes › Fundo › Cor do papel de
  parede › "original" volta às de sempre.
- **Troca de papel de parede como uma maré** (ou "suave", em Ajustes › Fundo).
- **Reduzir movimento** (Ajustes › Movimento): sem enfeites que se mexem
  sozinhos. O modo jogo também os tira (e a onda do som para).
- **Duas telas:** o painel fica na tela onde abriu; o atalho abre na tela em
  foco.
- **GPU** no painel Sistema (placas AMD).
- **Extensões locais** (opcional): veja `docs/extensoes.md`.

**Mais leve:** a onda do som gasta 60% menos CPU com música e nada em
silêncio; o painel de sistema deixou de abrir 240 processos por minuto.

**Compatibilidade:** atalhos, IPC e ajustes de antes continuam. O IPC
`toggle` com o painel aberto em outra tela agora traz o painel (antes,
fechava). Ajustes novos começam com o valor de fábrica; nada do que você já
escolheu muda.

**Recuperação:** uma extensão que trave o Maré: suba com `MK_SEM_EXTENSOES=1`
e desligue-a nos Ajustes. As folhas por assunto: Ajustes › Janelas.

## Revisão adversarial (30/11/2026)

Três revisores independentes leram as issues #14 a #26 contra o código, sem
ver as conclusões de quem implementou. O que acharam e foi corrigido:

- **Cores (#21):** imagem cinza virava azul (a cor de reserva do `matugen`);
  a cor de uma imagem podia chegar depois da troca seguinte; o tom agora
  segue a saturação da imagem e nunca tira contraste do texto; só o Ghostty
  do Mk recarrega; a capa remota de um player só com o ajuste ligado.
- **Leituras e Ajustes (#19, #16):** CPU sem leitura não vira 0%; gravação
  que falha avisa e tenta de novo; `ajustes.json` que existe e não abre
  avisa; `ui.scale` fora de 0,5–2 não sobe o Maré gigante; a rede não soma
  VPN, pontes e contêineres (contava em dobro).
- **Movimento e duas telas (#15, #17, #22):** "Reduzir movimento" tira o
  repique da folha; sem o shader, a ilha fica com a linha reta; Alt+Tab e
  `toggleAt` abrem na tela em foco; o fundo de cada tela mostra a folha dela.
- **Busca, extensões, mídia (#23, #25, #20, #24):** os recentes não repetem;
  o histórico não passa um nome exato na frente; `busca.json` conferido;
  texto de extensão desenhado puro e marcado como "extensão"; alvo sem
  usuário no endereço; o último player que tocou é lembrado; a ε aceita
  classes com espaço.
- **Ferramentas (#14, #26):** `mare-frames` falha quando não mede e ganhou
  `conferir`; `mare-baseline check`; a troca do `/usr/share/mk` é de uma
  vez e a das pastas devolve a antiga se a nova não entrar.

O que os revisores apontaram e fica como está, por decisão de produto: o tom
do papel de parede vem ligado ("sutil") e as folhas por assunto também, para
quem atualiza; um app de desenvolvimento aberto numa folha de projeto vai
para a α.

## Pendências (fora desta rodada)

Ficam abertas nas issues, cada uma com o que falta no último comentário:
ajustes por monitor (#16); OSD e notificações escolhendo a tela, e dois
monitores físicos (#17); SDF/shader para a forma do painel, sem
justificativa medida (#18); contrato de métricas com o MkPulso (#19); letras
sincronizadas (#20); adaptadores GTK/Qt (#21); outras transições (#22);
indicadores de projeto por folha (#24); o IPC `set` responde antes de o
Hyprland aplicar (#16); os testes de `tests/qml` conferem o texto do código,
não o comportamento (o que roda de verdade é o aninhado, à mão); e, para o
lançamento (#26), a instalação pela ISO, a atualização de uma versão
anterior e o hardware que não temos (Intel, NVIDIA).
