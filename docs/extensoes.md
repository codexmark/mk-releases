# Extensões do Maré

Extensões locais acrescentam ao Maré itens de busca e painéis, sem mexer no
código do shell (issue 25). São pastas suas, em `~/.config/mk/extensoes/`, fora
do que o `mk-update` substitui. **Nada carrega sozinho:** cada extensão achada
aparece em Ajustes › Sobre o Mk › Extensões e só roda depois de ligada lá (ou
por `qs -c mare ipc call mare extension <id> on`).

## O manifesto (API 1)

Cada extensão é uma pasta com o nome do `id` e um `manifesto.json`:

```json
{
  "api": 1,
  "id": "autor.nome",
  "nome": "Nome legível",
  "versao": "1.0.0",
  "descricao": "opcional",
  "tipo": "busca",
  "busca": { "itens": [ { "titulo": "Issues", "detalhe": "opcional", "palavras": "opcional", "abrir": "https://..." } ] }
}
```

| Campo | Regra |
|---|---|
| `api` | a versão da API; hoje `1`. Outra versão aparece como **incompatível** e não liga. |
| `id` | `autor.nome` em minúsculas, números e hífen, com pelo menos um ponto (o namespace evita colidir com os painéis do Mk e com outras extensões); igual ao nome da pasta. |
| `nome`, `versao` | obrigatórios; `descricao` é opcional. |
| `tipo` | `busca` ou `painel`. |
| `busca.itens` | de 1 a 200 itens com `titulo` e `abrir`; `abrir` é um endereço `http(s)` ou um caminho dentro da pasta pessoal (`~/...`), sem `..`. |
| `painel.arquivo` | um `.qml` da própria pasta (sem caminho). |

O manifesto tem no máximo 64 KiB. Quem valida é o `shell/mare/Extensions.js`
(testado no node); um manifesto inválido aparece nos Ajustes com o motivo e
não liga.

### Os dois tipos

- **busca** é só dado: os itens entram na busca da ilha (provedor
  `extensoes`, no máximo 5 por busca) e abrem pelo `xdg-open`, com o alvo como
  argumento, sem shell. Não roda código da extensão.
- **painel** é um arquivo QML que abre como os painéis do Mk (desce da ilha,
  com a mesma forma), pelo modo `ext:<id>`: pela busca (o nome da extensão)
  ou por `qs -c mare ipc call mare toggle ext:<id>`. Ele pode usar os tokens do
  Maré com `import qs` (`Theme`, `Motion`); o tamanho vem do `implicitWidth` e
  do `implicitHeight` dele.

## Segurança

- **Um painel não é isolado.** O QML roda dentro do processo do Maré, com os
  mesmos privilégios dele (o seu usuário): pode ler seus arquivos e rodar
  programas. Só ligue painéis que você mesmo escreveu ou leu. Não há sandbox
  e o Mk não alega ter uma.
- Extensões de busca não rodam código: só abrem endereços e arquivos seus.
- Nada é baixado, instalado ou ligado automaticamente; não há loja nem
  gerenciador remoto. Nada roda como root.
- **Sessão segura:** com `MK_SEM_EXTENSOES=1` no ambiente do Maré, nenhuma
  extensão roda (as ligadas aparecem como "ligada (sessão segura: não roda)").
- Um painel que não carrega (erro no QML) fecha, é desligado nesta sessão com
  o motivo nos Ajustes, e o erro fica no log do Maré; o resto do Maré segue.
  Um painel que trava o Maré (laço infinito, por exemplo) derruba o processo:
  suba com a sessão segura e desligue a extensão.

## Compatibilidade e depreciação

- A API muda de versão quando um campo muda de sentido ou sai. Campos novos e
  opcionais não mudam a versão.
- Um campo que sai continua aceito (e ignorado) por uma versão do Mk antes de
  virar erro, e a mudança vem nas notas da atualização.
- A interface de um painel com o Maré (`import qs`, os tokens do `Theme`) não
  tem compromisso de estabilidade ainda: os nomes dos tokens podem mudar
  enquanto a #15 consolida o sistema de design.

## Exemplos

Em `examples/extensoes/` (testados em `tests/js/Extensions.test.mjs`):

- `mk.exemplo-links`: busca, três itens (o repositório, as issues e `~/Work`).
- `mk.exemplo-relogio`: painel, a hora em algumas cidades, com os tokens do Maré.

Para experimentar: copie a pasta para `~/.config/mk/extensoes/`, abra os
Ajustes › Sobre o Mk, toque em "procurar de novo" e ligue.
