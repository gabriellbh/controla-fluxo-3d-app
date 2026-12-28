# 013 — Relatórios e CSV

**Status:** `completed` · **Arquivada em:** 25/12/2026 · **Decisões da §10 aprovadas em:** 24/12/2026 · **Depende de:** [011](../011-sales/spec.md) (arquivada) e [012](../012-dashboard/spec.md) validada · **Entrada:** [`docs/prompts/specs/013-reports.md`](../../../../../prompts/specs/013-reports.md)

## 1. Objetivo

Analisar faturamento, lucro, produtos e canais em um período e levar os dados para uma planilha.

## 2. Escopo

**Inclui:** quatro telas de relatório com filtros comuns, gráfico de evolução, exportação em CSV, links para as vendas e a correção da P27.

**Não inclui**

| Item | Onde fica |
| --- | --- |
| Relatório de vendas pendentes | A lista de vendas já as filtra |
| Backup em JSON | 014 |
| Relatório por categoria, metas, comparação entre períodos, PDF e envio por e-mail | Fora desta versão |

**Muda em specs arquivadas:** corrige `useListParams`, da 003, em que um filtro escolhido logo após outro apagava o anterior (P27). Vale para todas as listagens; nenhum outro comportamento delas muda.

**Substitui:** a página "Em construção" de `/reports`.

## 3. Pessoas e permissões

| Ação | Usuário ativo | Conta desativada ou excluída | Visitante |
| --- | --- | --- | --- |
| Consultar e exportar | Sim | Não recebe nenhum dado | Não |

Não há papéis (D4). A área só lê dados. As regras valem no banco, não só na tela.

## 4. Termos

| Termo | Definição |
| --- | --- |
| Faturamento | Soma do recebido dos itens, já com desconto |
| Taxas | Comissão + imposto + taxa fixa |
| Custos | Custo dos produtos + embalagem extra + frete pago pelo vendedor |
| Lucro | `faturamento − taxas − custos` |
| Margem | `lucro ÷ faturamento` do conjunto |

## 5. Requisitos funcionais

### Filtros

- **RF-013-01** — Exigir um período, que inicia no mês atual. Opções da §7.
- **RF-013-02** — Filtrar também por canal, produto e categoria, sozinhos ou juntos, em todos os relatórios. Categoria inclui "Sem categoria"; as listas incluem canais arquivados e produtos inativos.
- **RF-013-03** — Mostrar sempre as datas do período e os filtros ativos em texto. Trocar de aba mantém os filtros, e tudo fica no endereço.

### Relatórios

- **RF-013-04** — Apresentar a evolução em gráfico e tabela, agrupada por dia, semana ou mês. O agrupamento é automático e pode ser mudado (RN-013-12).
- **RF-013-05** — Ordenar as tabelas pelas colunas da §6 e mostrar o total do período em Evolução, Produtos e Canais.
- **RF-013-06** — De um produto ou canal, abrir as vendas correspondentes já filtradas (RN-013-14).
- **RF-013-07** — Mostrar sempre: "Indicadores gerenciais. Não substituem controles contábeis ou fiscais."

### CSV

- **RF-013-08** — Exportar Resumo, Evolução, Produtos, Canais, Sugerido × praticado e a lista detalhada de itens vendidos, com os filtros da tela.
- **RF-013-09** — Gerar arquivo para o Excel em português: acentos, separador `;`, vírgula decimal e datas `dd/mm/aaaa`.
- **RF-013-10** — O nome do arquivo traz o relatório e o período, como `relatorio-produtos_2026-12-01_a_2026-12-24.csv`.
- **RF-013-11** — Exportar todos os registros do filtro, não só a página visível. Sem dados, informar e não gerar arquivo.
- **RF-013-12** — Se a exportação falhar ou os dados mudarem durante ela, informar e não gerar arquivo parcial.

### Listagens do sistema

- **RF-013-13** — Escolher um filtro logo após outro mantém os dois, em todas as listagens (P27).

## 6. Telas

| Aba | Endereço | Conteúdo |
| --- | --- | --- |
| Resumo e evolução | `/reports` | Indicadores, gráfico e tabela por período |
| Produtos | `/reports/products` | Uma tabela que atende mais vendidos, maior lucro e maior margem |
| Canais | `/reports/channels` | Uma linha por canal |
| Sugerido × praticado | `/reports/prices` | Uma linha por produto |

| Relatório | Colunas ou indicadores | Ordenação |
| --- | --- | --- |
| Resumo | Faturamento; taxas, custos e a composição de cada um; lucro; margem média; vendas; unidades | — |
| Evolução | Período, vendas, unidades, faturamento, lucro, margem | Período (padrão, crescente), unidades, faturamento, lucro |
| Produtos | Produto, vendas, unidades, faturamento, lucro, margem | Todas; padrão: unidades, decrescente |
| Canais | Canal, vendas, unidades, faturamento, taxas, lucro, margem | Todas; padrão: faturamento, decrescente |
| Sugerido × praticado | Produto, unidades, sugerido médio, praticado médio, diferença em R$ e em % | Todas; padrão: unidades, decrescente |

Em Produtos, os atalhos "Mais vendidos", "Maior lucro" e "Maior margem" aplicam a ordenação decrescente correspondente e indicam qual está ativa.

| Situação | Conteúdo |
| --- | --- |
| Carregando | Esqueleto por bloco, com texto para leitor de tela |
| Falha em um bloco | Mensagem e "Tentar novamente"; os outros continuam |
| Nenhuma venda no filtro | "Nenhuma venda concluída no período." e, se houver canal, produto ou categoria, "Limpar filtros" |
| Período invertido | "A data inicial deve ser anterior ou igual à final." Nenhuma busca é feita |
| Período incompleto | "Informe as duas datas do período." Nenhuma busca é feita |
| Período longo demais | "O período pode ter no máximo 10 anos." Nenhuma busca é feita |
| Categoria filtrada | "A categoria é a atual do produto, não a do momento da venda." |
| Itens sem preço sugerido | "3 itens (12 unidades) sem preço sugerido ficaram fora desta comparação." |
| Produto inativo ou canal arquivado | Identificado em texto ao lado do nome |
| Exportando | Botão desabilitado com "Gerando arquivo…" |
| Arquivo pronto | Aviso "Arquivo gerado." |
| Exportação sem dados | "Não há dados para exportar." |
| Dados mudaram durante a exportação | "Os dados mudaram durante a exportação. Tente novamente." |

## 7. Período

Datas de São Paulo, com início e fim inclusivos. Exemplos para 24/12/2026.

| Opção | Intervalo | Exemplo |
| --- | --- | --- |
| Hoje | O dia | 24/12 |
| 7 dias | Hoje e os 6 anteriores | 18/12 a 24/12 |
| 30 dias | Hoje e os 29 anteriores | 25/11 a 24/12 |
| Mês atual (padrão) | Do dia 1º até hoje | 01/12 a 24/12 |
| Mês anterior | O mês inteiro | 01/11 a 30/11 |
| Ano atual | De 1º de janeiro até hoje | 01/01 a 24/12 |
| Personalizado | Datas escolhidas; inicia com o intervalo em uso | — |

O endereço guarda a opção, não as datas: um link salvo com "Mês atual" acompanha o calendário. Só o personalizado guarda datas.

## 8. Regras

- **RN-013-01** — Usar somente vendas concluídas, pela data da venda.
- **RN-013-02** — A margem de qualquer conjunto é `lucro total ÷ faturamento total`, nunca a média das margens. Sem faturamento, aparece como "—".
- **RN-013-03** — Todos os relatórios somam os valores rateados dos itens. Sem filtro de produto ou categoria, o resultado é igual ao das vendas inteiras.
- **RN-013-04** — Produtos e canais são agrupados pelo cadastro e mostram o nome atual. O CSV de itens traz os nomes registrados na venda.
- **RN-013-05** — Categoria é a atual do produto.
- **RN-013-06** — Sugerido médio é o preço sugerido dos itens ponderado pela quantidade; praticado médio é `recebido ÷ unidades`. Os dois usam só itens com preço sugerido. A diferença é `praticado − sugerido`, calculada sobre os valores já em centavos, e o percentual é sobre o sugerido.
- **RN-013-07** — A tela informa quantos itens e unidades ficaram fora por não ter preço sugerido. Produto sem nenhum item comparável não aparece. Sugerido médio igual a zero deixa o percentual como "—".
- **RN-013-08** — A comparação de preços não tem linha de total, porque misturaria produtos diferentes.
- **RN-013-09** — No CSV, texto digitado não pode ser executado como fórmula. O que começar com `=`, `+`, `-`, `@`, tabulação ou quebra de linha, inclusive nas formas largas desses sinais, recebe uma tabulação no início. O mesmo vale para texto só com algarismos, para não perder zeros à esquerda de um SKU.
- **RN-013-10** — "Vendas" conta vendas distintas com ao menos um item no filtro, mesmo que o produto ocupe duas linhas.
- **RN-013-11** — Os valores vêm dos retratos salvos. Mudar custo, preço ou taxas de um cadastro não altera relatórios.
- **RN-013-12** — Agrupar por dia até 31 dias, por semana até 180 e por mês acima disso. Só são oferecidos agrupamentos com até 366 pontos. Se o escolhido deixar de caber, volta o automático.
- **RN-013-13** — A semana começa na segunda-feira. Semana ou mês cortado pelo filtro mostra só os dias incluídos. Períodos sem venda aparecem com zero.
- **RN-013-14** — O link para as vendas leva datas, situação "Concluída" e os filtros de canal e produto. A lista de vendas soma a venda inteira e não filtra por categoria; a tela avisa isso em Produtos e, com filtro de produto ou categoria, em Canais.
- **RN-013-15** — Em empate na ordenação: maior faturamento e depois nome. Em Sugerido × praticado: mais unidades e depois nome. Valor "—" fica por último nas duas direções.
- **RN-013-16** — O CSV segue a ordenação da tela, não tem linha de total nem de filtros e traz números sem símbolo nem separador de milhar. A unidade vai no cabeçalho.
- **RN-013-17** — O CSV de Evolução inclui os períodos zerados. Sem nenhuma venda no filtro, nenhum arquivo é gerado.

**Colunas dos arquivos com mais dados que a tela**

| Arquivo | Colunas |
| --- | --- |
| Resumo (uma linha) | Início, fim, vendas, unidades, faturamento, comissão, imposto, taxa fixa, total de taxas, custo dos produtos, embalagem extra, frete, total de custos, lucro, margem |
| Produtos | As da tela, mais SKU, categoria, situação, taxas e custos |
| Canais | As da tela, mais situação e custos |
| Itens vendidos | Número da venda, data, canal, produto, SKU, categoria atual, quantidade, preço praticado, preço sugerido, bruto, desconto, recebido, comissão, imposto, taxa fixa, custo dos produtos, embalagem extra, frete, lucro |

## 9. Requisitos não funcionais e critérios de aceite

- **RNF-013-01** — WCAG AA, uso completo por teclado e uso em 360 px, sem rolagem lateral da página. O gráfico não depende só de cor, e a tabela traz os mesmos dados.
- **RNF-013-02** — Nenhum valor passa por ponto flutuante (D34), inclusive no CSV.
- **RNF-013-03** — Somas, filtros, ordenação e paginação de produtos, canais e preços acontecem no banco.
- **RNF-013-04** — A CSP não é afrouxada, e nenhuma dependência é adicionada.

**Critérios de aceite**

- **CA-013-01** — Vendas com lucro de R$ 50,00 sobre R$ 100,00 e R$ 10,00 sobre R$ 900,00 mostram margem de 6,00%.
- **CA-013-02** — Às 23h30 de São Paulo do último dia, "Hoje" ainda é esse dia, e uma venda registrada nele entra no período, em qualquer fuso do computador.
- **CA-013-03** — Pendentes e canceladas não alteram os relatórios.
- **CA-013-04** — A soma dos produtos, a dos canais e a da evolução são iguais ao resumo.
- **CA-013-05** — Filtrar por um produto em venda com vários itens considera só a parte dele.
- **CA-013-06** — O CSV abre no Excel em português com colunas, acentos e números corretos, e a soma das colunas é igual aos totais da tela.
- **CA-013-07** — Exportar mais de 1.000 itens gera o arquivo completo, sem repetição.
- **CA-013-08** — Um produto chamado `=1+1` aparece como texto na planilha, e o SKU `00123` mantém os zeros.
- **CA-013-09** — Produto inativo e canal arquivado com vendas no período aparecem.
- **CA-013-10** — Duas unidades com sugerido de R$ 30,00 e uma de R$ 24,00, recebendo R$ 75,00 no total, mostram sugerido de R$ 28,00, praticado de R$ 25,00, diferença de −R$ 3,00 e −10,71%. Um item sem sugerido é contado à parte e não muda esses valores.
- **CA-013-11** — De 01/12/2026 a 24/12/2026, por semana, a primeira linha é de 01/12 a 06/12, e uma semana sem vendas aparece com zero.
- **CA-013-12** — Renomear um produto mantém uma só linha, com o nome atual; o CSV de itens traz o nome antigo.
- **CA-013-13** — Com um período que cubra todas as vendas e sem outros filtros, faturamento, lucro, vendas e unidades são iguais aos do dashboard (completa o CA-012-04).
- **CA-013-14** — O banco não entrega dado algum a visitante nem a conta desativada.
- **CA-013-15** — Dois filtros escolhidos em sequência imediata ficam os dois no endereço, em relatórios e em vendas.
- **CA-013-16** — Recarregar ou compartilhar o endereço repete aba, período, filtros, agrupamento e ordenação.

## 10. Decisões confirmadas em 24/12/2026

1. Quatro abas, com um só relatório de produtos e três atalhos de ordenação (§6).
2. A correção da P27 entra nesta spec (RF-013-13).
3. Sem relatório de vendas pendentes (§2).
4. Semana a partir de segunda-feira (RN-013-13).
5. Atalhos de período até hoje, guardados no endereço pelo nome (§7).
6. Período de até 10 anos e evolução com até 366 pontos (RN-013-12).
7. Link para as vendas com aviso de diferença (RN-013-14).
8. "Sem categoria" no filtro (RF-013-02).
9. Canais agrupados pelo cadastro; nome da venda no CSV de itens (RN-013-04).
10. Comparação só com itens que têm sugerido, sem total (RN-013-06, RN-013-08).
11. CSV sem linhas de total nem de filtros, com o nome da RF-013-10.
12. Tabulação contra fórmulas (RN-013-09) e conferência manual no Excel pelo usuário.
13. Gráfico em SVG próprio, sem biblioteca.

## 11. Detalhes incluídos ao escrever, confirmados em 25/12/2026

1. A tabulação também protege texto só com algarismos, como o SKU `00123` (RN-013-09).
2. Desempates e posição de "—" (RN-013-15).
3. Exportação interrompida se os dados mudarem durante a leitura (RF-013-12).
4. Colunas extras dos arquivos (§8) e coluna de margem na evolução (§6).
5. Textos da §6.
