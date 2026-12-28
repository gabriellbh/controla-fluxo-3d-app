# 011 — Vendas

**Status:** `completed` · **Arquivada em:** 24/12/2026 · **Direção e decisões da §10 aprovadas em:** 24/12/2026 · **Depende de:** 001 a 009 (arquivadas) e [010](../010-products/spec.md) validada · **Entrada:** [`docs/prompts/specs/011-sales.md`](../../../../../prompts/specs/011-sales.md)

## 1. Objetivo

Registrar vendas com um ou mais produtos e conhecer o lucro real, preservando os valores do momento.

## 2. Escopo

**Inclui:** registro, lista com filtros e totais, detalhe, edição, conclusão, cancelamento, exclusão e cópia de vendas; rateio por item; resumo de vendas no detalhe do produto; bloqueio da exclusão de produto vendido, com oferta de inativação.

**Não inclui**

| Item | Onde fica |
| --- | --- |
| Indicadores e gráficos | 012 |
| Relatórios e CSV | 013 |
| Vendas no backup JSON | 014 |
| Estoque, emissão fiscal, cadastro de clientes, integração com marketplaces | Fora desta versão |
| Frete pago pelo cliente | Não é registrado (RN-011-12) |

**Relação com a 010:** esta spec entrega o que ela deixou para cá: resumo de vendas (RF-010-07), exclusão bloqueada (RF-010-11 e CA-010-06), venda de produto manual (CA-010-02), vendas iguais após recálculo (CA-010-05) e produto inativo fora de novas vendas (RN-010-06 da entrada). Nada mais muda em produtos.

## 3. Pessoas e permissões

| Ação | Usuário ativo | Conta desativada ou excluída | Visitante |
| --- | --- | --- | --- |
| Listar e consultar vendas e totais | Sim | Não | Não |
| Registrar e duplicar | Sim | Não | Não |
| Editar, concluir e cancelar pendente ou concluída | Sim, exceto voltar concluída a pendente | Não | Não |
| Alterar venda cancelada | Não | Não | Não |
| Excluir pendente ou cancelada | Sim | Não | Não |
| Excluir concluída | Não | Não | Não |

Não há papéis (D4). As regras valem no banco, não só na tela.

## 4. Termos

| Termo | Significado |
| --- | --- |
| Bruto | Soma de quantidade × preço praticado. |
| Recebido | Bruto menos desconto. É o faturamento quando a venda está concluída. |
| Retrato | Nome, SKU, custo, preços e lucro estimado do produto, e nome e taxas do canal, copiados para a venda. |
| Rateio | Parte de cada total da venda que cabe a cada item. |
| Custos extras | Embalagem extra mais frete pago pelo vendedor. |

## 5. Dados

**Venda**

| Campo | Obrigatório | Validação |
| --- | --- | --- |
| Número | — | Só leitura; sequencial, dado pelo banco |
| Data | Sim | Inicia com hoje (São Paulo); não futura em venda concluída |
| Canal | Sim | Ativo e configurado; o já salvo pode ser mantido |
| Situação | Sim | Concluída (padrão) ou pendente ao registrar |
| Desconto | Não | Em R$ (2 casas) ou em % (2 casas, de 0 a 100); entre zero e o bruto; vazio é zero |
| Comissão e imposto | Sim | Em %, 2 casas, maiores ou iguais a zero; a soma é menor que 100% |
| Taxa fixa | Sim | Maior ou igual a zero, 2 casas |
| Forma da taxa fixa | Se a taxa for maior que zero | Por unidade ou por pedido |
| Embalagem extra | Não | Maior ou igual a zero, 2 casas; vazio é zero |
| Frete pago pelo vendedor | Não | Maior ou igual a zero, 2 casas; vazio é zero |
| Observações | Não | Até 2.000 caracteres |
| Motivo do cancelamento | Não | Até 500 caracteres; só em venda cancelada |

**Item** (ao menos um, até 100 por venda)

| Campo | Obrigatório | Validação |
| --- | --- | --- |
| Produto | Sim | Ativo; o inativo já salvo pode ser mantido |
| Quantidade | Sim | Inteiro de 1 a 999.999; inicia em 1 |
| Preço unitário praticado | Sim | Maior ou igual a zero, 2 casas; inicia com o preço padrão |

## 6. Requisitos funcionais

### Registrar

- **RF-011-01** — Adicionar um ou mais produtos ativos, buscando por nome ou SKU. O preço padrão é sugerido e editável.
- **RF-011-02** — Ao escolher o canal, sugerir suas taxas, que podem ser ajustadas nesta venda.
- **RF-011-03** — Informar desconto em reais ou percentual sobre o total dos itens e mostrar o equivalente.
- **RF-011-04** — Mostrar em tempo real bruto, desconto, recebido, comissão, imposto, taxa fixa, custo dos produtos, custos extras, lucro e margem.
- **RF-011-05** — Mostrar como a taxa fixa foi aplicada, por exemplo "4 unidades × R$ 4,00" ou "1 pedido × R$ 4,00".
- **RF-011-06** — Alertar sobre prejuízo e pedir confirmação ao salvar, sem impedir a venda.
- **RF-011-07** — Salvar como concluída (padrão) ou pendente.

### Consultar

- **RF-011-08** — Listar número, data, canal, produtos, unidades, recebido, lucro, margem e situação, com as mais recentes primeiro e paginação.
- **RF-011-09** — Filtrar por período, produto, canal e situação, inclusive combinados. Tudo fica no endereço.
- **RF-011-10** — Mostrar quantidade de vendas, unidades, recebido e lucro do filtro, com concluídas e pendentes separadas. Canceladas não entram.
- **RF-011-11** — O detalhe mostra itens com rateio, valores, custos, taxas, lucro, datas, autoria e motivo do cancelamento.

### Alterar

- **RF-011-12** — Editar pendentes e concluídas. Canceladas são somente leitura.
- **RF-011-13** — Concluir uma pendente, revisando a data.
- **RF-011-14** — Cancelar uma pendente ou concluída, com confirmação e motivo opcional.
- **RF-011-15** — Excluir só pendentes e canceladas, com confirmação. Concluída precisa ser cancelada antes.
- **RF-011-16** — Duplicar abre um registro não salvo, conforme a RN-011-24.

```text
Pendente ──► Concluída ──► Cancelada
    └─────────────────────────▲
```

### Nos produtos

- **RF-011-17** — O detalhe do produto mostra unidades vendidas, recebido, lucro e data da última venda, só de concluídas, com link para a lista de vendas filtrada por ele.
- **RF-011-18** — Excluir produto presente em qualquer venda é recusado, com explicação e, se ele estiver ativo, a oferta de "Inativar".

## 7. Regras

### Cálculo

| Regra | Fórmula |
| --- | --- |
| **RN-011-01** Bruto | Soma de `quantidade × preço praticado` |
| **RN-011-02** Desconto | Valor informado, ou `bruto × percentual`; entre zero e o bruto |
| **RN-011-03** Recebido | `bruto − desconto` |
| **RN-011-04** Taxas | `recebido × comissão`, `recebido × imposto` e taxa fixa |
| **RN-011-05** Custo dos produtos | Soma de `quantidade × custo unitário do retrato` |
| **RN-011-06** Custos extras | `embalagem extra + frete pago pelo vendedor` |
| **RN-011-07** Lucro | `recebido − taxas − custo dos produtos − custos extras` |
| **RN-011-08** Margem efetiva | `lucro ÷ recebido`; "não aplicável" quando o recebido for zero |

- **RN-011-09** — Taxa fixa por unidade é multiplicada pelo total de unidades; por pedido, é cobrada uma vez por venda. As "unidades por pedido" do produto não entram aqui.
- **RN-011-10** — São arredondados para centavos, meio para cima: bruto do item, desconto, comissão, imposto, taxa fixa e custo do item. O lucro usa os valores já arredondados.
- **RN-011-11** — Embalagem extra inicia em zero, com o aviso "A embalagem já incluída no custo do produto não deve ser informada aqui".
- **RN-011-12** — O frete pago pelo cliente não é registrado nem compõe o faturamento.

### Rateio por item

- **RN-011-13** — Ratear o desconto pelo bruto. Ratear comissão, imposto, taxa por pedido, embalagem extra e frete pelo recebido de cada item. Taxa por unidade segue a quantidade.
- **RN-011-14** — Se a base do rateio for zero, usar a quantidade.
- **RN-011-15** — Os centavos restantes vão para os itens com maior fração descartada; em empate, para o primeiro. A soma dos itens é sempre igual ao total da venda.

### Preservação

- **RN-011-16** — Mudanças em produto, simulação, canal ou configuração não alteram vendas registradas.
- **RN-011-17** — Ao editar, a venda é recalculada com as taxas e os custos do retrato. Itens não trocados mantêm o deles.
- **RN-011-18** — Trocar um produto captura os valores atuais só do novo item. Trocar o canal captura as taxas atuais do novo canal, descartando as ajustadas à mão.
- **RN-011-19** — Produto inativo já presente na venda pode ser mantido nela.
- **RN-011-20** — Concluir uma pendente mantém o retrato. A tela permite atualizá-lo antes, mostrando a diferença: mudam custos, preços de referência e taxas do canal; o preço praticado, o desconto e os custos extras não mudam.
- **RN-011-21** — Venda cancelada conserva os valores no detalhe, mas sai de faturamento, lucro e unidades vendidas, inclusive frete e taxas já gastos.
- **RN-011-22** — A data não pode ser futura em venda concluída. Pendente aceita data futura.
- **RN-011-23** — Venda e itens são gravados juntos ou nada é gravado. O número não se repete nem é reutilizado; pode haver saltos. Alteração feita por outra pessoa não é sobrescrita.

### Cópia, filtros e gravação

- **RN-011-24** — A cópia leva produtos, quantidades e canal, com preços, custos e taxas **atuais**, data de hoje e situação concluída. Desconto, frete, embalagem extra e observações começam vazios. Produto inativo ou canal arquivado precisa ser trocado ou removido antes de salvar.
- **RN-011-25** — O mesmo produto pode ocupar mais de uma linha da venda.
- **RN-011-26** — Com filtro por produto, a lista e os totais consideram a venda inteira, e a tela avisa isso. O resumo no detalhe do produto usa só o rateio dos itens dele.
- **RN-011-27** — Os valores gravados são os mostrados na tela ao salvar. Se o produto ou o canal mudar com o formulário aberto, a venda fica com o que a pessoa viu.
- **RN-011-28** — O lucro unitário estimado do retrato usa preço padrão, custo e taxas salvas no produto, como na RN-010-06.

## 8. Telas

| Tela | Endereço | Conteúdo |
| --- | --- | --- |
| Vendas | `/sales` | Filtros, totais, tabela e "Nova venda" |
| Nova venda | `/sales/new` | Formulário e resumo em tempo real |
| Cópia | `/sales/new?from=:id` | Formulário preenchido |
| Detalhe | `/sales/:id` | Valores, itens, autoria e ações |
| Edição | `/sales/:id/edit` | Formulário |

Os quatro estados de tela, conflito, falta de rede, saída sem salvar e registro inexistente seguem a constituição §6.

| Situação | Conteúdo |
| --- | --- |
| Nenhuma venda | "Nenhuma venda registrada", com "Nova venda" |
| Nenhum resultado no filtro | "Nenhuma venda encontrada", com "Limpar filtros" |
| Período invertido | "A data inicial deve ser anterior ou igual à final." Nenhuma busca é feita |
| Filtro por produto | "Os totais consideram a venda inteira, não só este produto." |
| Falha só nos totais | "Não foi possível carregar os totais." e "Tentar novamente"; a lista continua |
| Sem itens | "Adicione ao menos um produto." |
| Busca de produto sem resultado | "Nenhum produto ativo encontrado." |
| Desconto acima do bruto | No campo: "O desconto não pode passar do total dos itens." |
| Data futura em concluída | No campo: "A data não pode ser futura em uma venda concluída." |
| Prejuízo no resumo | "Esta venda dá prejuízo de R$ 3,20." |
| Prejuízo ao salvar | "Salvar com prejuízo?", com o valor; "Salvar mesmo assim" e "Voltar" |
| Recebido zero | Margem "Não aplicável" |
| Cópia com item indisponível | No item ou canal: "Produto inativo. Troque ou remova." ou "Canal arquivado. Escolha outro." |
| Concluir | Data, lucro atual, "Atualizar valores" e a tabela de diferenças |
| Atualizar sem diferença | "Os valores já estão atualizados." |
| Cancelar | "Cancelar a venda nº 12?", motivo e "Ela sai do faturamento e não poderá mais ser alterada." |
| Edição de cancelada pelo endereço | "Venda cancelada não pode ser alterada.", com link para o detalhe |
| Excluir | "Excluir a venda nº 12?" e "Esta ação não pode ser desfeita." |
| Produto sem vendas concluídas | "Nenhuma venda concluída." |
| Produto com venda, ao excluir | "Este produto tem vendas e não pode ser excluído." e "Inativar", se estiver ativo |

## 9. Requisitos não funcionais e critérios de aceite

- **RNF-011-01** — WCAG AA, uso completo por teclado e uso em 360 px, sem rolagem lateral da página.
- **RNF-011-02** — Nenhum valor passa por ponto flutuante (D34), inclusive totais lidos do banco. A conta existe só no motor (D50).
- **RNF-011-03** — Filtros, paginação e totais acontecem no banco.
- **RNF-011-04** — A CSP não é afrouxada.

**Exemplo de referência** — item A, 3 × R$ 28,40 com custo de R$ 10,202105; item B, 1 × R$ 20,00 com custo de R$ 7,50. Desconto de R$ 5,20, comissão de 14%, imposto de 6%, taxa de R$ 4,00 por pedido, embalagem extra de R$ 2,00 e frete de R$ 10,00.

| | Item A | Item B | Venda |
| --- | ---: | ---: | ---: |
| Bruto | 85,20 | 20,00 | 105,20 |
| Desconto | 4,21 | 0,99 | 5,20 |
| Recebido | 80,99 | 19,01 | 100,00 |
| Comissão | 11,34 | 2,66 | 14,00 |
| Imposto | 4,86 | 1,14 | 6,00 |
| Taxa fixa | 3,24 | 0,76 | 4,00 |
| Custo dos produtos | 30,61 | 7,50 | 38,11 |
| Embalagem extra | 1,62 | 0,38 | 2,00 |
| Frete | 8,10 | 1,90 | 10,00 |
| **Lucro** | **21,22** | **4,67** | **25,89** |

A margem efetiva é 25,89%. Com a taxa por unidade, são R$ 16,00 de taxa e lucro de R$ 13,89.

**Critérios de aceite**

- **CA-011-01** — O exemplo de referência é reproduzido por teste, inclusive o rateio.
- **CA-011-02** — É possível registrar vendas com um e com vários produtos, inclusive produto manual.
- **CA-011-03** — Desconto maior que o bruto é recusado; desconto de 100% é aceito, e a margem aparece como não aplicável.
- **CA-011-04** — Após mudar custo e preço do produto e taxas do canal, a venda antiga permanece idêntica.
- **CA-011-05** — Corrigir a observação de uma venda antiga não altera valores.
- **CA-011-06** — Cancelar retira a venda dos totais e do resumo do produto, mas mantém seu detalhe.
- **CA-011-07** — Uma pendente não entra no faturamento até ser concluída.
- **CA-011-08** — Uma venda concluída não pode ser excluída diretamente, nem fora da tela.
- **CA-011-09** — Se a gravação de um item falhar, a venda inteira não é criada.
- **CA-011-10** — Filtros por período, produto, canal e situação funcionam em conjunto, e os totais correspondem a eles.
- **CA-011-11** — Produto com venda não é excluído, nem fora da tela, e pode ser inativado; inativo, não aparece em nova venda e continua nas antigas.
- **CA-011-12** — Concluir sem atualizar mantém o retrato; atualizar mostra a diferença antes de gravar.
- **CA-011-13** — Fora da tela, o banco recusa alterar venda cancelada, voltar concluída a pendente e concluir com data futura.
- **CA-011-14** — Duas pessoas alteram a mesma venda: a segunda recebe o aviso de conflito, e nada é sobrescrito.
- **CA-011-15** — O banco recusa toda operação de visitante e de conta desativada.
- **CA-011-16** — Duplicar uma venda com produto inativo não permite salvar até trocá-lo ou removê-lo; a original não muda.

## 10. Decisões confirmadas em 24/12/2026

1. Cancelada sai de todos os totais, inclusive frete e taxas já gastos (RN-011-21).
2. Filtro por produto soma a venda inteira, com aviso (RN-011-26).
3. Conteúdo da cópia (RN-011-24).
4. Mesmo produto em mais de uma linha (RN-011-25).
5. Pendente aceita data futura (RN-011-22).
6. Conteúdo do resumo no produto (RF-011-17).

## 11. Detalhes incluídos ao escrever, a confirmar na revisão

**Os oito itens foram aprovados pelo usuário em 24/12/2026, na validação do arquivamento, sem alteração.**

1. Limites que a entrada não definia: 100 itens por venda, quantidade até 999.999, observações com 2.000 caracteres e motivo com 500.
2. Comissão mais imposto abaixo de 100%, como nos canais e produtos (§5).
3. Vale o que estava na tela ao salvar, mesmo que o cadastro mude nesse intervalo (RN-011-27).
4. "Atualizar valores" ao concluir não muda preço praticado, desconto nem custos extras (RN-011-20).
5. Os totais do filtro mostram quantidade de vendas, unidades, recebido e lucro (RF-011-10).
6. A nova venda inicia com o canal padrão, se ele estiver ativo e configurado.
7. Venda cancelada também impede excluir o produto, porque o detalhe dela é mantido (RF-011-18).
8. Textos da §8.
