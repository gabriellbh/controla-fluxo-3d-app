# M012 — Início

**Depende de:** M008, M010, M011. **Web:** 012.

## Objetivo

Mostrar em poucos segundos como vai o negócio e levar às tarefas mais comuns.

## Regras do web que valem

Indicadores da §4 da 012, RN-012-01 a RN-012-10 e as funções do [contrato](supabase-contract.md#funções-de-leitura).

## Requisitos funcionais

- **RF-M012-01** — Primeiro, faturamento e lucro efetivo, com o estimado e a diferença. Depois, pendentes. A tela informa que os números são de todo o período.
- **RF-M012-02** — Últimas 5 vendas, últimas 5 simulações e 5 produtos mais vendidos, com link para o detalhe e para a lista.
- **RF-M012-03** — Indicadores secundários recolhidos: quantidades, custo médio, preço médio, horas e energia, com explicação de cada um.
- **RF-M012-04** — Botão de criação com Nova simulação, Registrar venda e Novo produto.
- **RF-M012-05** — Resumo das configurações só quando houver pendência; completo, fica em Configurações.
- **RF-M012-06** — Em instalação sem registros, mostrar os primeiros passos no lugar dos números, com o que já foi feito.
- **RF-M012-07** — Cada bloco carrega e falha sozinho, com a própria nova tentativa. Puxar atualiza todos.
- **RF-M012-08** — Mostrar o lembrete de backup conforme a M014.
- **RF-M012-09** — Atualizar ao abrir, ao voltar para a aba e depois de gravar venda, simulação ou produto.

## Critérios de aceite

- **CA-M012-01** — Todos os indicadores são iguais aos do web no mesmo momento.
- **CA-M012-02** — Uma concluída de R$ 100,00, uma pendente de R$ 50,00 e uma cancelada de R$ 30,00 mostram R$ 100,00 e R$ 50,00.
- **CA-M012-03** — Faturamento, lucro e pendentes aparecem sem rolar em tela de 360 × 640 com fonte padrão.
- **CA-M012-04** — Falha em "Mais vendidos" não afeta os outros blocos.
- **CA-M012-05** — Média sem dados aparece como `—`; soma sem dados, como zero.

## Pontos a confirmar

- Mostrar também o mês atual, que no celular é mais útil que todo o período? **Proposta:** sim, com um seletor entre "Este mês" e "Todo o período". `report_summary` já atende faturamento, lucro, vendas e unidades; lucro estimado e pendentes continuam só no total. Até confirmar, vale todo o período.
