# 012 — Dashboard

**Status:** `completed` · **Arquivada em:** 25/12/2026 · **Spec aprovada em:** 24/12/2026 · **Depende de:** 001 a 009 (arquivadas), [010](../010-products/spec.md) e [011](../011-sales/spec.md) validadas · **Entrada:** [`docs/prompts/specs/012-dashboard.md`](../../../../../prompts/specs/012-dashboard.md)

## 1. Objetivo

Oferecer uma visão rápida do negócio e atalhos para as tarefas mais comuns.

## 2. Escopo

**Inclui:** indicadores de todo o período, lucro estimado e efetivo, últimas simulações e vendas, produtos mais vendidos, atalhos, resumo das configurações e primeiros passos.

**Não inclui**

| Item | Onde fica |
| --- | --- |
| Filtro por período, evolução e gráficos | 013 |
| Exportação | 013 |
| Personalização dos blocos e metas | Fora desta versão |

**Substitui:** a tela inicial provisória da 003 (RF-003-18), que mostrava "Em construção" e o status de conexão permanente. O teste da conexão (RF-001-18, CA-001-11) passa a valer pelo aviso da RF-012-10.

## 3. Pessoas e permissões

| Ação | Usuário ativo | Conta desativada ou excluída | Visitante |
| --- | --- | --- | --- |
| Consultar o dashboard | Sim | Não vê nenhum dado | Não |

Não há papéis (D4). A tela só lê dados. As regras valem no banco, não só na tela.

## 4. Indicadores

Consideram todos os registros, sem limite de data ou de volume.

| Indicador | Definição | Explicação na tela |
| --- | --- | --- |
| Simulações | Total de simulações salvas | "Simulações salvas." |
| Produtos | Total cadastrado e quantidade de ativos | "12 ativos no catálogo." |
| Vendas | Total de concluídas; pendentes à parte | "Vendas concluídas. 3 pendentes." |
| Faturamento | Soma do recebido das concluídas | "Valor recebido das vendas concluídas, já com desconto." |
| Valor pendente | Soma do recebido das pendentes | "Vendas pendentes. Não entra no faturamento." |
| Lucro estimado | Soma de `quantidade × lucro unitário estimado` dos itens das concluídas | "Previsto com o preço padrão e as taxas do produto no momento da venda." |
| Lucro efetivo | Soma do lucro das concluídas | "Depois de descontos, taxas, custos e frete de cada venda." |
| Diferença | `lucro efetivo − lucro estimado` | "Reflete preço praticado, descontos, taxas e custos extras." |
| Preço médio de venda | `recebido ÷ unidades` das concluídas | "Valor recebido por unidade vendida." |
| Custo médio por peça | `soma do custo dos lotes ÷ soma das peças` | "Média das simulações, não da produção real." |
| Horas simuladas | Soma do tempo de impressão dos lotes | "Tempo de impressão das simulações, não da produção real." |
| Energia estimada | Soma do consumo em kWh | "Consumo das simulações, não da produção real." |

## 5. Requisitos funcionais

- **RF-012-01** — Mostrar os indicadores da §4 em cards, com a explicação sempre visível.
- **RF-012-02** — Mostrar lucro estimado e efetivo lado a lado, com a diferença em reais.
- **RF-012-03** — Listar as 5 últimas simulações e as 5 últimas vendas, com link para o detalhe de cada uma e para a lista completa. A situação da venda aparece em texto, inclusive "Cancelada".
- **RF-012-04** — Listar os 5 produtos mais vendidos, com unidades, faturamento e link para o produto.
- **RF-012-05** — Oferecer atalhos para Nova simulação, Novo produto e Registrar venda.
- **RF-012-06** — Resumir as configurações: tarifa e data de atualização, manutenção, hora de trabalho, impressora padrão, canal padrão e pendências, com link para cada área.
- **RF-012-07** — Mostrar o valor das vendas pendentes separado do faturamento.
- **RF-012-08** — Em instalação nova, apresentar os primeiros passos da §7.
- **RF-012-09** — A falha de um bloco não impede a exibição dos demais; cada um tem sua nova tentativa.
- **RF-012-10** — Mostrar o aviso de conexão só quando houver problema, como no login.

## 6. Regras

- **RN-012-01** — Vendas canceladas não entram em nenhum indicador financeiro nem em produtos mais vendidos. Pendentes só entram na contagem e no valor pendentes.
- **RN-012-02** — Média sem dados aparece como "—", nunca `R$ 0,00`. Somas e contagens sem dados aparecem como zero.
- **RN-012-03** — Os totais usam os retratos salvos, nunca os cadastros atuais.
- **RN-012-04** — Os indicadores consideram todos os registros, independentemente do volume.
- **RN-012-05** — Horas, energia e custo médio vêm de simulações, e o texto deixa isso claro.
- **RN-012-06** — Valores são arredondados só no fim, meio para cima. A diferença é calculada sobre os dois lucros já em centavos, para conferir com o que a tela mostra.
- **RN-012-07** — Mais vendidos: ordem por unidades; em empate, maior faturamento; depois, nome. O faturamento é o recebido rateado dos itens (RN-011-13).
- **RN-012-08** — Os itens são agrupados pelo produto, com o nome atual, mesmo que ele tenha sido renomeado. Produto inativo aparece, identificado.
- **RN-012-09** — Últimas simulações seguem a data de criação. Últimas vendas seguem a ordem da lista de vendas: data da venda e número, decrescentes. Uma pendente com data futura pode aparecer no topo.
- **RN-012-10** — Os indicadores são consultados de novo sempre que a tela é aberta.

## 7. Primeiros passos

Aparecem enquanto não houver nenhuma simulação, produto ou venda, em qualquer situação. Ocupam o lugar dos indicadores, das listas e da lista de pendências. Atalhos e resumo das configurações continuam.

| Passo | Pronto quando | Link |
| --- | --- | --- |
| 1. Configurar custos | Há tarifa e há manutenção, geral ou da impressora padrão | Parâmetros gerais |
| 2. Completar a impressora | Uma impressora não arquivada tem valor de aquisição, vida útil e potência | Edição da padrão; sem padrão, a lista |
| 3. Cadastrar filamento | Há um rolo não arquivado ou um tipo de material com custo padrão | Novo rolo |
| 4. Fazer a primeira simulação | O bloco desaparece ao salvar a primeira | Nova simulação |

- Cada passo mostra em texto "Pronto" ou "Falta fazer". Os passos não bloqueiam uns aos outros.
- Se um dado não puder ser lido, só o passo dele mostra "Não foi possível verificar", com nova tentativa; o link continua.
- Se não for possível saber se a instalação é nova, a tela mostra os blocos normais, com o erro no que falhou.

## 8. Tela

Endereço `/`, título "Dashboard". Ordem dos blocos: aviso de conexão, atalhos, vendas e lucros, simulações e produtos, listas, configurações.

| Situação | Conteúdo |
| --- | --- |
| Carregando | Um esqueleto por bloco, com texto para leitor de tela |
| Erro no bloco | Mensagem do erro e "Tentar novamente" dentro do bloco |
| Nenhuma simulação | "Nenhuma simulação salva." e "Nova simulação" |
| Nenhuma venda | "Nenhuma venda registrada." e "Registrar venda" |
| Nenhuma venda concluída | Em mais vendidos: "Nenhuma venda concluída." |
| Parâmetro sem valor | "Não configurado" |
| Sem impressora ou canal padrão | "Nenhuma impressora padrão" ou "Nenhum canal padrão" |
| Impressora ou canal padrão com dados faltando | "Incompleta" ou "Não configurado", ao lado do nome |

## 9. Requisitos não funcionais e critérios de aceite

- **RNF-012-01** — WCAG AA, uso completo por teclado e uso em 360 px, sem rolagem lateral da página.
- **RNF-012-02** — Nenhum valor passa por ponto flutuante (D34).
- **RNF-012-03** — Somas e classificação acontecem no banco; nenhuma lista completa é baixada para somar.
- **RNF-012-04** — A CSP não é afrouxada, e nenhuma dependência é adicionada.

**Critérios de aceite**

- **CA-012-01** — Sem registros, a tela mostra os primeiros passos e não apresenta erros.
- **CA-012-02** — Uma venda concluída de R$ 100,00, uma pendente de R$ 50,00 e uma cancelada de R$ 30,00 mostram faturamento de R$ 100,00 e pendente de R$ 50,00.
- **CA-012-03** — Um lote de 1 peça a R$ 10,00 e outro de 4 peças com total de R$ 20,00 resultam em custo médio de R$ 6,00.
- **CA-012-04** — Os totais conferem com os da lista de vendas sem filtro. A conferência com os relatórios é da 013.
- **CA-012-05** — Os indicadores continuam corretos com mais de 1.000 vendas.
- **CA-012-06** — Mudar custo, preço ou nome de um produto não altera os lucros exibidos.
- **CA-012-07** — Com a consulta de vendas falhando, simulações, produtos e configurações aparecem, e "Tentar novamente" recupera só o bloco.
- **CA-012-08** — Em empate de unidades, o produto de maior faturamento vem primeiro; itens repetidos do mesmo produto são somados.
- **CA-012-09** — O banco não entrega dado algum a visitante nem a conta desativada.
- **CA-012-10** — Salvar a primeira simulação e voltar ao dashboard troca os primeiros passos pelos indicadores, sem recarregar a página.

## 10. Decisões confirmadas em 24/12/2026

1. Primeiros passos no lugar dos indicadores enquanto não houver simulação, produto nem venda (§7).
2. "Cadastrar filamento" vale com rolo ativo ou tipo com custo padrão (§7).
3. Últimas vendas na ordem da lista, inclusive pendente futura (RN-012-09).
4. Status de conexão só em caso de problema (RF-012-10).
5. Diferença é efetivo menos estimado, em reais, com explicação (RF-012-02).

## 11. Detalhes incluídos ao escrever, confirmados em 24/12/2026

1. Manutenção própria da impressora padrão também conclui o passo 1, porque prevalece sobre a geral.
2. Qualquer impressora não arquivada e completa conclui o passo 2, mesmo que não seja a padrão.
3. Desempate final dos mais vendidos por nome (RN-012-07).
4. Textos das §§4 e 8.
