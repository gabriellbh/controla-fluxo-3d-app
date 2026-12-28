# Componentes

O nome é o mesmo no design, aqui e no código. Todos têm toque de no mínimo 48 × 48.

| Componente | Variações | Estados | Onde aparece |
| --- | --- | --- | --- |
| `CfNavBar` | — | aba atual, outras | Abas e detalhes. Nunca em formulário |
| `CfHeroValue` | com e sem apoio; cor de lucro ou prejuízo | — | Início, detalhes, resultado, rolo |
| `CfSection` | com e sem ação | — | Início, detalhes, configurações |
| `CfButton` | principal, secundário, texto, destrutivo, destrutivo cheio; 52 ou 48 de altura | normal, desabilitado, salvando | Todas |
| `CfFooterActions` | um ou dois botões | lado a lado; empilhado com fonte ampliada | Formulários e folhas |
| `CfField` | texto, decimal, senha, várias linhas; com prefixo e unidade | normal, em edição, com erro, vazio, só leitura, **ajustado** | Formulários |
| `CfSelectField` | com e sem ícone | com valor, vazio | Material, impressora, canal, data |
| `CfSearchField` | — | vazio, em edição | Listas e escolha de produto ou material |
| `CfStepper` | — | normal, no mínimo | Peças no lote, quantidade na venda |
| `CfChip` | filtro, ordenação, opção | normal, selecionado | Listas, folhas de filtro, relatórios |
| `CfSegmented` | 2 opções | selecionado | Margem ou markup, rolos ou tipos, gráfico ou tabela |
| `CfStatus` | 15 situações | — | Listas, detalhes, campo ajustado |
| `CfListRow` | com miniatura, com detalhe, com seta | normal, cancelado, inativo | Listas e Início |
| `CfKeyValue` | normal, destaque | com valor, não informado | Detalhes e resultado |
| `CfPairWrap` | — | lado a lado; em duas linhas | Dentro de linhas e barras |
| `CfAccordionSection` | — | aberta, fechada, com erro | Nova simulação, extras da venda |
| `CfSummaryBar` | simulação, venda | com valores, compacto com teclado, com dados faltando, prejuízo | Nova simulação, Registrar venda |
| `CfPriceRuler` | com e sem preço testado | acima e abaixo do mínimo | Simulação, produto, testar um preço |
| `CfProfitLedger` | venda, item | lucro, prejuízo, cancelada | Detalhe e conta da venda, rateio |
| `CfCostBars` | — | — | Simulação, produto |
| `CfNote` | informação, pendência, erro, sem conexão; no conteúdo ou em faixa | com e sem ação | Todas |
| `CfEmptyState` | vazio, filtro sem resultado, erro, bloqueio | — | Listas, detalhes, avisos |
| `CfSkeleton` | — | — | Carregamento |
| `showCfSheet` | com e sem rodapé | — | Filtros, ações, resultado, rateio |
| `showCfDialog` | — | — | Confirmações |

## Sem componente próprio

- **Gráfico de evolução:** a biblioteca é decisão da M013. Cores `chart1` e `chart2`; as colunas de faturamento e de lucro também diferem em largura e forma, e a tabela traz os mesmos dados.
- **Tabela de comparação:** feita na M009, com a coluna de rótulos fixa.
- **Miniatura de produto:** depende do carregamento de fotos da M010. 56 na venda, 64 na lista, 112 no detalhe; sem foto, borda tracejada e ícone.
- **Aviso breve de sucesso:** `SnackBar` com o tema do aplicativo.

## Diferenças entre o código e o design

- Com a fonte ampliada, quando rótulo e valor não cabem lado a lado, o design alinha o valor à direita, na linha de baixo. O `CfPairWrap` o deixa à esquerda.
