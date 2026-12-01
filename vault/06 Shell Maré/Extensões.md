---
camada: "06 Shell Maré"
tags:
  - mk
  - maré
  - extensões
fontes:
  - "docs/extensoes.md"
  - "shell/mare/Extensions.js"
  - "shell/mare/Extensions.qml"
  - "shell/mare/scripts/mare-extensions"
  - "examples/extensoes/mk.exemplo-links/manifesto.json"
---

# Extensões

Pastas locais em `~/.config/mk/extensoes/<id>/` que acrescentam itens de busca (só dados) ou painéis (QML que roda dentro do Maré). Issue 25. O contrato completo, a segurança e a política de depreciação estão em `docs/extensoes.md`.

## Como funciona

- `scripts/mare-extensions` lista os manifestos (uma linha JSON por pasta, sem rodar nada); o `Extensions.js` valida (API 1, id `autor.nome` igual ao nome da pasta, alvos só `http(s)` ou da pasta pessoal); o `Extensions.qml` guarda as ligadas (`extensions.enabled`) e diz o que roda.
- **Nada roda sem ser ligado** (Ajustes › Sobre o Mk › Extensões, ou `extension <id> on` pelo IPC). Com `MK_SEM_EXTENSOES=1`, nenhuma roda.
- Busca: os itens entram no provedor `extensoes` da [[Busca e calculadora]] e abrem pelo `xdg-open`, sem shell.
- Painel: o modo `ext:<id>` abre por um `Loader` próprio do [[Painel líquido (Tide)]] (o `switch` dos painéis do Mk não sabe de extensão); o QML pode usar `import qs` para o `Theme`. Se não carrega, fecha e a extensão é desligada nesta sessão, com o motivo.

## Por quê assim

- **Opt-in, local, sem download**: um painel roda com os privilégios do Maré; não há sandbox, e o Mk não finge ter.
- **Dados antes de código**: o que dá para fazer com dados (links, arquivos) não precisa rodar no processo do shell.

## Ligações

[[Busca e calculadora]], [[Painel líquido (Tide)]], [[IPC do Maré]], [[Ajustes]].
