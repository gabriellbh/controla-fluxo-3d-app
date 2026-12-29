# 009 — Histórico e comparação de simulações

**Status:** `planned` · **Aprovada em:** 28/12/2026 · **Depende de:** 008 · **Entrada:** [M009](../../../../../prompts/009-simulation-history.md) · **Web:** [009](../../../../../web/sdd/specs/archive/2026/009-simulation-history/spec.md)

## 1. Objetivo

Encontrar, corrigir, reaproveitar e comparar simulações, sem que o tempo ou a mudança de um cadastro altere os valores salvos.

## 2. Escopo

**Inclui:** busca, filtros e ordem da lista; edição; cópia; atualização de parâmetros; volta para Em análise; exclusão; comparação de 2 a 4 simulações; "Comparar canais" no detalhe, que veio da 008.

**Não inclui**

| Item | Onde fica |
| --- | --- |
| Criar produto, produtos originados no detalhe e o aviso deles ao excluir | M010 |
| Histórico de versões e exportação | Fora desta versão, como no web |

**Muda na [008](../008-simulation/spec.md):** a lista simples (RF-M008-16) dá lugar à RF-M009-01 e à RF-M009-02, e "Nova simulação" no detalhe (RF-M008-13) passa para o menu.

## 3. Requisitos funcionais

### Lista

- **RF-M009-01** — Listar nome, data, canal, peças, custo por peça, preço sugerido, margem e situação, com as mais recentes primeiro.
- **RF-M009-02** — Buscar por nome. Filtrar por situação, canal, impressora, tipo de material e período, uma opção por grupo, combinados. Ordenar por Mais recentes, Nome, Menor custo, Maior preço e Maior margem.

### Detalhe

- **RF-M009-03** — O detalhe da 008, só com o que foi salvo.
- **RF-M009-04** — "Editar" fica visível, ao lado de "Aprovar" quando em análise. No menu: "Voltar para Em análise", se aprovada; "Atualizar parâmetros", se há o que atualizar; "Nova simulação", "Duplicar", "Comparar com outras" e "Excluir".
- **RF-M009-09** — "Comparar canais" no detalhe. Tocar em um canal abre a edição com ele escolhido, sem gravar.

### Editar, duplicar e atualizar

- **RF-M009-05** — Editar e duplicar abrem o formulário da 008 com os valores salvos. A edição tem um só botão, "Salvar alterações", e volta ao detalhe. A cópia é uma simulação nova, com " (cópia)" no nome e os dois botões da 008.
- **RF-M009-06** — Se os cadastros mudaram ou um item foi arquivado, avisar no detalhe, na edição e na cópia. **Atualizar parâmetros** mostra o que muda, antes e depois, os substitutos a escolher e o efeito em custo, mínimo, sugerido e lucro. "Aplicar" leva ao formulário; só salvar grava.

### Comparar

- **RF-M009-07** — A seleção começa pelo botão de comparar da lista, por toque longo ou por "Comparar com outras", que já marca a simulação aberta.
- **RF-M009-08** — Tabela com uma coluna por simulação, rolagem para o lado e coluna de rótulos fixa. A primeira é a referência. Um botão leva à última coluna.

## 4. Regras

Do web, sem mudança: RN-009-01 a RN-009-28. Próprias:

- **RN-M009-01** — Simulação salva com regras de cálculo mais novas que as do aplicativo pode ser consultada, comparada com outras, aprovada, voltada para Em análise e excluída. Editar, duplicar, atualizar parâmetros, testar preço e comparar canais pedem a atualização do aplicativo (RN-M007-06).
- **RN-M009-02** — Edição e cópia não usam rascunho: sair com alteração só pergunta se é para descartar. O rascunho de uma simulação nova continua guardado e não é alterado por elas.
- **RN-M009-03** — O aviso do detalhe é informação de apoio. Se os cadastros não puderem ser lidos, o detalhe abre sem ele (DA14).
- **RN-M009-04** — A seleção se mantém ao buscar, filtrar, ordenar e carregar mais. É perdida ao fechar a seleção ou sair da lista. Voltar da comparação a mantém.
- **RN-M009-05** — As linhas da comparação são as do web (RF-009-10), com o resultado primeiro, mais "Material" e "Custo do lote", que o design traz. "Material" é texto, sem diferença.
- **RN-M009-06** — Atualizar os cadastros em segundo plano pode fazer o aviso aparecer, mas nunca muda um número do formulário aberto que venha do salvo.

## 5. Telas

| Tela | Rota | Design |
| --- | --- | --- |
| Lista | `/simulations` | [Simulacoes](../../../../../design-controla-fluxo-3d/telas/2-simulacoes/Simulacoes.png), [Filtros](../../../../../design-controla-fluxo-3d/telas/2-simulacoes/SimulacaoFiltros.png), [Ordenar](../../../../../design-controla-fluxo-3d/telas/2-simulacoes/Ordenar.png) |
| Seleção | a própria lista | [Selecionar](../../../../../design-controla-fluxo-3d/telas/2-simulacoes/SimulacaoSelecionar.png) |
| Comparação | `/simulations/compare?ids=a,b` | [Comparar](../../../../../design-controla-fluxo-3d/telas/2-simulacoes/SimulacaoComparar.png) |
| Detalhe | `/simulations/:id` | [Detalhe](../../../../../design-controla-fluxo-3d/telas/2-simulacoes/SimulacaoDetalhe.png), [Menu](../../../../../design-controla-fluxo-3d/telas/2-simulacoes/SimulacaoMenu.png), [Excluir](../../../../../design-controla-fluxo-3d/telas/7-acesso-e-estados/ExcluirConfirmar.png) |
| Edição | `/simulations/:id/edit` | o formulário da 008 |
| Cópia | `/simulations/new?from=:id` | o formulário da 008 |
| Atualizar parâmetros | sobre o formulário | [Atualizar](../../../../../design-controla-fluxo-3d/telas/2-simulacoes/SimulacaoAtualizar.png) |
| Regras mais novas | no lugar do formulário | [AtualizarApp](../../../../../design-controla-fluxo-3d/telas/7-acesso-e-estados/AtualizarApp.png) |

**Diferenças em relação ao design**

- O botão dos filtros diz "Ver simulações", sem a contagem, como nas listas de rolos e impressoras.
- A seleção mantém os botões de filtro e ordem: um filtro ativo não pode ficar escondido.
- "Criar produto" e a frase sobre o produto, ao excluir, chegam com a 010.
- Os substitutos não foram desenhados; usam as folhas de escolha do formulário.

### Mensagens

Valem as da [§7 da 009 do web](../../../../../web/sdd/specs/archive/2026/009-simulation-history/spec.md#situações). Próprias, ou com o texto do design:

| Situação | Conteúdo |
| --- | --- |
| Cadastros mudaram, no detalhe | "Os cadastros mudaram depois desta simulação. Os valores salvos continuam iguais." e "Ver o que mudou" |
| Rodapé de Atualizar parâmetros | "Peso, tempo e valores que você ajustou à mão continuam iguais. Nada é gravado até você salvar a simulação." |
| Só um substituto a escolher, sem outra mudança | A lista do que mudou não aparece; fica só a escolha |
| Seleção | "Escolha de 2 a 4" no título e "Comparar 3 simulações" no botão; com uma, desativado e "Selecione ao menos 2." |
| Regras mais novas | "Atualize o aplicativo para editar" e o texto do design |
| Excluir | "Excluir a simulação Suporte de fone?", "Ela some do histórico, e isso não pode ser desfeito.", "Excluir simulação" e "Manter" |

## 6. Critérios de aceite

- **CA-M009-01** — Mudar rolo, kWh e taxas no web não altera nenhum número do detalhe.
- **CA-M009-02** — Corrigir só o nome mantém todos os números e a versão das regras.
- **CA-M009-03** — Os casos de teste do web para edição e atualização passam com os mesmos valores.
- **CA-M009-04** — Atualizar parâmetros e cancelar não grava nada nem muda o formulário. Aplicar e sair sem salvar também não grava.
- **CA-M009-05** — Filtros combinados devolvem o mesmo total que o web, também com dois materiais do mesmo tipo.
- **CA-M009-06** — Três simulações são comparadas em 360 px, com diferenças e destaques iguais aos do web.
- **CA-M009-07** — Editar a mesma simulação nos dois sistemas gera conflito para o segundo, nas duas ordens.
- **CA-M009-08** — Com o kWh mudado no cadastro, alterar só o peso recalcula com o kWh salvo.
- **CA-M009-09** — Trocar o rolo busca só o custo dele; voltar ao original recupera o custo salvo.
- **CA-M009-10** — Simulação com impressora arquivada pode ter nome e peso alterados. Atualizar parâmetros exige outra impressora.
- **CA-M009-11** — Atualizar parâmetros mantém a comissão ajustada à mão.
- **CA-M009-12** — Editar a cópia não altera a original.
- **CA-M009-13** — Uma aprovada editada continua aprovada e pode voltar para Em análise.
- **CA-M009-14** — Simulação criada às 23h30 em São Paulo aparece no filtro daquele dia, com o aparelho em qualquer fuso.
- **CA-M009-15** — Simulação com versão de regras mais nova abre no detalhe, e nenhum caminho, nem o endereço direto, leva a recalculá-la.
- **CA-M009-16** — Duplicar com um rascunho guardado não o apaga.
- **CA-M009-17** — Seleção e comparação funcionam só com o leitor de tela, que informa nome, estado e contagem.

## 7. Pontos confirmados em 28/12/2026

1. **Rascunho na edição e na cópia.** Só a simulação nova tem rascunho (RN-M009-02), porque guardar uma edição exigiria tratar a versão do registro na volta, dias depois. Custo aceito: se o sistema encerrar o aplicativo durante uma edição ou cópia, o que foi digitado se perde.
2. **"Comparar canais" no detalhe.** Tocar em um canal abre a edição com ele escolhido (RF-M009-09).
3. **Linhas da comparação.** As do web, mais as duas do design (RN-M009-05).

Não há pendência de requisito.
