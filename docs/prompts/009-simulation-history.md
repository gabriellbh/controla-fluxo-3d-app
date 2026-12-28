# M009 — Histórico e comparação de simulações

**Depende de:** M008. **Web:** 009.

## Objetivo

Encontrar, reaproveitar e comparar simulações, sem que o tempo altere seus valores.

## Regras do web que valem

RN-009-01 a RN-009-28 e as decisões D59 a D62. A camada de valores salvos sobre os cadastros atuais (`savedValues`, `keepSavedResult` e `parameterUpdate` do web) é portada com os mesmos casos de teste.

## Requisitos funcionais

- **RF-M009-01** — Listar nome, data, canal, peças, custo por peça, preço sugerido, margem e situação, com as mais recentes primeiro.
- **RF-M009-02** — Buscar por nome; filtrar por situação, impressora, canal, tipo de material e período; ordenar por data, nome, custo, preço ou margem.
- **RF-M009-03** — O detalhe mostra resultado, composição, parâmetros do retrato com os ajustes marcados, observações e autoria. Vem só do que foi salvo.
- **RF-M009-04** — Ações: Aprovar ou voltar para Em análise, Editar, Duplicar e Excluir. As menos usadas ficam em menu.
- **RF-M009-05** — Editar e duplicar abrem o formulário da M008 com os valores do retrato.
- **RF-M009-06** — Se os cadastros mudaram, avisar e oferecer **Atualizar parâmetros**: lista do que muda, antes e depois, substitutos para itens arquivados e efeito no custo e no preço. Só grava ao salvar.
- **RF-M009-07** — Comparar de 2 a 4. A seleção começa por ação no menu da lista ou por toque longo.
- **RF-M009-08** — A comparação mostra a referência e uma outra por vez, ou todas com rolagem horizontal e a coluna de rótulos fixa. O design decide.

## Critérios de aceite

- **CA-M009-01** — Mudar rolo, kWh e taxas no web não altera nada no detalhe do aplicativo.
- **CA-M009-02** — Corrigir só o nome mantém todos os números e a versão das regras.
- **CA-M009-03** — Os casos de teste de edição e atualização do web passam no aplicativo com os mesmos valores.
- **CA-M009-04** — Atualizar parâmetros e cancelar não grava nada.
- **CA-M009-05** — Filtros combinados devolvem o mesmo total que o web.
- **CA-M009-06** — Três simulações são comparadas em 360 px, com diferenças e destaques iguais aos do web.
- **CA-M009-07** — Editar a mesma simulação nos dois sistemas gera conflito para o segundo.

## Pontos a confirmar

Nenhum.
