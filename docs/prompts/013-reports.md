# M013 — Relatórios e CSV

**Depende de:** M011. **Web:** 013.

## Objetivo

Analisar um período pelo celular e enviar os dados para uma planilha.

## Regras do web que valem

RN-013-01 a RN-013-17 e RF-013-01 a RF-013-12.

## Requisitos funcionais

- **RF-M013-01** — Quatro visões: Resumo e evolução, Produtos, Canais e Sugerido × praticado. Trocar de visão mantém os filtros.
- **RF-M013-02** — Período e filtros sempre visíveis em texto, com as mesmas opções do web, e editáveis em folha inferior.
- **RF-M013-03** — Evolução em gráfico de faturamento e lucro, com o valor ao tocar, e os mesmos dados em tabela. Agrupamento automático, que pode ser mudado.
- **RF-M013-04** — Produtos, canais e preços em cartões, com ordenação e total quando fizer sentido. Tocar abre as vendas já filtradas.
- **RF-M013-05** — Mostrar sempre "Indicadores gerenciais. Não substituem controles contábeis ou fiscais."
- **RF-M013-06** — Exportar cada relatório e os itens vendidos em CSV e abrir o compartilhamento do sistema, com andamento e opção de cancelar.

## Regras

- **RN-M013-01** — O CSV é **igual byte a byte** ao do web para os mesmos dados, filtros e ordenação: codificação, separador, proteção contra fórmulas, cabeçalhos e nome do arquivo. Vetores gerados pelo web conferem isso.
- **RN-M013-02** — O arquivo temporário fica na área privada e é apagado depois do compartilhamento e na abertura seguinte.
- **RN-M013-03** — O gráfico não depende só de cor e tem descrição para o leitor de tela, que pode usar a tabela.

## Critérios de aceite

- **CA-M013-01** — Totais iguais aos do web para o mesmo período e filtros.
- **CA-M013-02** — Lucros de R$ 50,00 sobre R$ 100,00 e de R$ 10,00 sobre R$ 900,00 dão margem de 6,00%.
- **CA-M013-03** — Mais de 1.000 itens são exportados por completo; se os dados mudarem durante a leitura, nenhum arquivo é gerado.
- **CA-M013-04** — Um produto chamado `=1+1` abre como texto no Excel.
- **CA-M013-05** — Sem vendas no filtro, a tela informa e não compartilha arquivo vazio.
- **CA-M013-06** — O período "Mês atual" usa o calendário de São Paulo em qualquer fuso.
- **CA-M013-07** — As oito áreas do web são alcançadas em até dois toques a partir do Início (CA-M003-01). Exige a M012 pronta; se ela vier depois, o critério passa para ela.

## Pontos a confirmar

Nenhum.
