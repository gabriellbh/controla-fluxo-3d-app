# 007 — Motor de cálculo

**Status:** `completed` · **Arquivada em:** 24/12/2026 · **Requisitos confirmados em:** 24/12/2026 · **Depende de:** 001 a 006 (arquivadas), só pelas convenções e pela aritmética decimal · **Entrada:** [`docs/prompts/specs/007-pricing-engine.md`](../../../../../prompts/specs/007-pricing-engine.md)

## 1. Objetivo

Definir as regras únicas de custo, preço, taxas e lucro usadas por simulações, produtos e vendas. O motor recebe valores e devolve resultados ou erros. Não lê cadastros, não acessa o banco e não formata textos.

## 2. Escopo

**Inclui:** custo do lote e unitário, participação de cada componente, preço mínimo e sugerido, avaliação de um preço qualquer e validação das entradas.

**Não inclui**

| Item | Onde fica |
| --- | --- |
| Escolha da potência e da manutenção que valem | Já feita na 004 e na 006 |
| Custo por kg de um rolo | Já feito na 005 |
| Telas, mensagens de erro, gráfico e gravação de simulações | 008 |
| Totais, descontos e rateio da venda | 011 |

Não há tela, rota, tabela nem migration nesta spec.

## 3. Pessoas e permissões

O motor não expõe dados nem ações, portanto não tem matriz de permissões. O acesso continua decidido pelo banco (D27), nas specs que gravarem resultados.

## 4. Requisitos funcionais

- **RF-007-01** — Calcular o custo do lote a partir dos dados da impressão, com o valor de cada componente, o total, o custo unitário, o consumo de energia, o custo por grama e o custo por hora.
- **RF-007-02** — Informar a participação de cada componente no total do lote.
- **RF-007-03** — Calcular o preço mínimo e o sugerido a partir do custo unitário e das condições de venda, nos modos markup e margem.
- **RF-007-04** — Avaliar qualquer preço, sugerido ou digitado: taxas, lucro, margem líquida e se há prejuízo.
- **RF-007-05** — Recusar entradas inválidas com a lista completa de erros, cada um com o campo e o motivo.
- **RF-007-06** — Calcular custo e preço em etapas separadas, para comparar canais com a mesma impressão.

## 5. Entradas

| Grupo | Valor | Regra |
| --- | --- | --- |
| Lote | Peças | Inteiro ≥ 1 |
| Lote | Tempo de impressão | Minutos inteiros, > 0 |
| Materiais | Peso em gramas, por material | ≥ 0; ao menos um > 0 |
| Materiais | Custo por kg, por material | ≥ 0 |
| Energia | Potência média (W) | > 0 |
| Energia | Valor do kWh | ≥ 0 |
| Impressora | Valor de aquisição | ≥ 0 |
| Impressora | Vida útil (h) | > 0 |
| Impressora | Manutenção por hora | ≥ 0 |
| Trabalho | Preparação, acabamento e montagem | Minutos inteiros, ≥ 0 |
| Trabalho | Valor da hora | ≥ 0; obrigatório só com tempo de trabalho > 0 |
| Outros | Reserva para falhas (%) | De 0 a menos de 100 |
| Outros | Embalagem por peça | ≥ 0 |
| Outros | Custos adicionais do lote | ≥ 0 |
| Venda | Comissão e imposto (%) | ≥ 0; soma < 100 |
| Venda | Taxa fixa | ≥ 0 |
| Venda | Forma da taxa fixa | Por unidade ou por pedido; obrigatória só com taxa > 0 |
| Venda | Unidades por pedido | Inteiro ≥ 1; só na taxa por pedido; 1 se não informado |
| Venda | Modo de preço | Markup ou margem |
| Venda | Markup (%) | ≥ 0; pode passar de 100; só no modo markup |
| Venda | Margem (%) | ≥ 0; comissão + imposto + margem < 100; só no modo margem |
| Avaliação | Preço | ≥ 0 |

Peso, tempos e custos adicionais são totais do lote. Só a embalagem é por peça. Percentuais vão de 0 a 100, como nos cadastros: `14.00` é 14%. Nas fórmulas, aparecem como fração.

## 6. Regras

### Precisão

- **RN-007-01** — Usar aritmética decimal, nunca ponto flutuante binário, para dinheiro, pesos e percentuais.
- **RN-007-02** — Manter precisão nas etapas intermediárias. Custos unitários e por grama têm pelo menos 6 casas.
- **RN-007-03** — Arredondar para centavos só na apresentação, no preço praticado e nos totais da venda (011). O padrão é meio centavo para cima.
- **RN-007-04** — O preço mínimo é arredondado sempre para cima, ao próximo centavo. Um valor já exato em centavos não sobe.
- **RN-007-05** — Taxas, lucro e margem são calculados sobre o preço já arredondado para centavos.
- **RN-007-35** — O resíduo das dízimas é eliminado antes de arredondar para centavos, para não criar nem perder um centavo.

### Custo do lote

| Regra | Fórmula |
| --- | --- |
| **RN-007-06** Horas | `minutos ÷ 60` |
| **RN-007-07** Material | Soma de `(gramas ÷ 1.000) × custo por kg` |
| **RN-007-08** Energia | `(watts ÷ 1.000) × horas × valor do kWh` |
| **RN-007-09** Depreciação | `(valor da impressora ÷ vida útil) × horas` |
| **RN-007-10** Manutenção | `manutenção por hora × horas` |
| **RN-007-11** Mão de obra | `(preparação + acabamento + montagem) × valor da hora`, com os tempos em horas |
| **RN-007-12** Base de falhas | `material + energia + depreciação + manutenção` |
| **RN-007-13** Reserva | `base ÷ (1 − falhas) − base` |
| **RN-007-14** Embalagem | `embalagem por peça × peças` |
| **RN-007-15** Total do lote | `base + reserva + mão de obra + embalagem + adicionais` |
| **RN-007-16** Custo unitário | `total do lote ÷ peças` |

- **RN-007-17** — A reserva não incide sobre mão de obra, embalagem ou adicionais.
- **RN-007-18** — O total soma a base uma vez e só o acréscimo da reserva.
- **RN-007-19** — O aquecimento não é cobrado à parte, pois a potência média considera o ciclo completo.
- **RN-007-20** — `custo por grama = total do lote ÷ peso total` e `custo por hora = total do lote ÷ horas de impressão`. São indicadores do custo completo, distintos do custo do filamento por grama.
- **RN-007-36** — `participação = componente ÷ total do lote`. Com total zero, é "não aplicável". Os valores exatos somam 100%; a soma dos exibidos pode diferir por arredondamento e não é ajustada.

### Preço

`C` é o custo unitário, `T` a soma de comissão e imposto, `M` a margem desejada e `F` a taxa fixa por unidade.

- **RN-007-21** — Taxa por unidade: `F = taxa fixa`. Taxa por pedido: `F = taxa fixa ÷ unidades por pedido`.
- **RN-007-22** — Preço mínimo: `(C + F) ÷ (1 − T)`.
- **RN-007-23** — Modo markup: `(C × (1 + markup) + F) ÷ (1 − T)`. As taxas já estão embutidas (D12).
- **RN-007-24** — Modo margem: `(C + F) ÷ (1 − T − M)`.
- **RN-007-25** — Total de taxas: `preço × T + F`.
- **RN-007-26** — Lucro por unidade: `preço − C − total de taxas`.
- **RN-007-27** — Margem líquida: `lucro ÷ preço`. Com preço zero, é "não aplicável".
- **RN-007-28** — Taxas nunca entram em `C`.
- **RN-007-34** — O preço sugerido nunca fica abaixo do mínimo. Se o arredondamento causar isso, usa-se o mínimo.
- **RN-007-37** — Há prejuízo quando o lucro exato é menor que zero, mesmo que ele seja exibido como R$ 0,00.
- **RN-007-38** — O preço avaliado é arredondado para centavos antes do cálculo.

### Validações

- **RN-007-29** — Recusar valores negativos, não numéricos ou infinitos.
- **RN-007-30** — Aplicar os limites da §5. O limite de 0 a 59 minutos é garantido pelo campo de duração, que entrega o total em minutos.
- **RN-007-31** — Exigir falhas < 100%, `T` < 100% e, no modo margem, `T + M` < 100%.
- **RN-007-32** — Aceitar zero em custo por kg, tarifa, valor da impressora, manutenção, tempos de trabalho, valor da hora, embalagem, adicionais, reserva, taxas, margem e markup.
- **RN-007-33** — Cada erro identifica o campo e o motivo. Nunca devolver resultado parcial como final nem trocar erro por zero.
- **RN-007-39** — Devolver todos os erros de uma vez, separando "não informado" de "inválido". No material, o erro indica a linha.
- **RN-007-40** — Valor vazio nunca é tratado como zero. As únicas ausências aceitas são as indicadas na §5: valor da hora sem tempo de trabalho, forma da taxa fixa com taxa zero, unidades por pedido e o percentual do modo não escolhido.
- **RN-007-41** — Erro nas condições de venda não impede o resultado do custo, que é uma etapa própria. Sem custo válido, não há preço.

## 7. Exemplo de referência

Valores fictícios, que viram teste automatizado.

**Entrada:** 4 peças; 5 h 30 min; 120 g a R$ 110,00/kg; 80 W; R$ 0,95/kWh; impressora de R$ 2.400,00 e 6.000 h; manutenção de R$ 0,20/h; 30 min de trabalho no total a R$ 30,00/h; falhas de 5%; embalagem de R$ 1,50 por peça; R$ 2,00 de adicionais.

| Componente | Exato | Exibido | Participação |
| --- | ---: | ---: | ---: |
| Filamento | 13,20 | R$ 13,20 | 32,35% |
| Energia (0,440 kWh) | 0,418 | R$ 0,42 | 1,02% |
| Depreciação | 2,20 | R$ 2,20 | 5,39% |
| Manutenção | 1,10 | R$ 1,10 | 2,70% |
| Reserva para falhas | 0,890421… | R$ 0,89 | 2,18% |
| Mão de obra | 15,00 | R$ 15,00 | 36,76% |
| Embalagem | 6,00 | R$ 6,00 | 14,70% |
| Adicionais | 2,00 | R$ 2,00 | 4,90% |
| **Total do lote** | **40,808421…** | **R$ 40,81** | **100,00%** |
| **Custo unitário** | **10,202105…** | **R$ 10,20** | |

**Preço:** comissão de 14%, imposto de 6% e taxa fixa de R$ 4,00.

| Cenário | Mínimo | Sugerido | Taxas | Lucro | Margem real |
| --- | ---: | ---: | ---: | ---: | ---: |
| Margem 30%, taxa por unidade | R$ 17,76 | R$ 28,40 | R$ 9,68 | R$ 8,52 | 29,99% |
| Markup 100%, taxa por unidade | R$ 17,76 | R$ 30,51 | R$ 10,10 | R$ 10,21 | 33,45% |
| Margem 30%, sem taxa fixa | R$ 12,76 | R$ 20,40 | R$ 4,08 | R$ 6,12 | 29,99% |

Com taxa por pedido e 2 unidades por pedido, `F` é R$ 2,00: o mínimo passa a R$ 15,26 e o sugerido, com margem de 30%, a R$ 24,40.

## 8. Requisitos não funcionais

- **RNF-007-01** — O motor é formado por funções puras: a mesma entrada dá sempre o mesmo resultado, sem alterar a entrada.
- **RNF-007-02** — Não depende de React, Supabase nem código de tela, e não acrescenta dependência ao projeto.
- **RNF-007-03** — Os erros usam identificadores, não textos. As mensagens em pt-BR ficam na 008.

Acessibilidade, estados de tela e responsividade não se aplicam aqui; valem na 008.

## 9. Critérios de aceite

- **CA-007-01** — Todos os valores do exemplo de referência são reproduzidos por testes.
- **CA-007-02** — 100 g a R$ 110,00/kg mais 20 g a R$ 150,00/kg custam R$ 14,00.
- **CA-007-03** — 1 h 30 min equivale a 1,5 h, não a 1,3 h.
- **CA-007-04** — O mesmo lote dividido por 1 e por 4 peças mantém o total de custos compartilhados; só a embalagem varia.
- **CA-007-05** — Reserva de 0% não altera o custo; 99,99% é aceita; 100% é recusada.
- **CA-007-06** — No exemplo, vender a R$ 17,76 não gera prejuízo e a R$ 17,75 gera.
- **CA-007-07** — Aumentar mão de obra ou embalagem não altera o valor da reserva.
- **CA-007-08** — Há testes para filamento, energia, minutos, depreciação, manutenção, mão de obra, falhas, rateio entre as peças, markup, margem, taxas percentuais e fixas e entradas inválidas.
- **CA-007-09** — O motor é testado sem abrir navegador nem acessar o Supabase.
- **CA-007-10** — Com markup de 100%, o lucro por unidade é igual ao custo unitário, com diferença máxima de um centavo, em canais com e sem taxas.
- **CA-007-11** — Com markup ou margem de 0%, o preço sugerido é igual ao mínimo.
- **CA-007-12** — 1 peça, 20 min, 1.000 W a R$ 1,00/kWh e manutenção de R$ 2,00/h, com os demais custos e taxas em zero, têm preço mínimo de R$ 1,00, não de R$ 1,01.
- **CA-007-13** — Sem tempo de trabalho, o valor da hora vazio é aceito; com 1 min, é recusado como "não informado".
- **CA-007-14** — Um material sem peso é aceito ao lado de outro com peso; todos sem peso são recusados.
- **CA-007-15** — Uma entrada com tarifa vazia, zero peças e potência negativa devolve os três erros juntos.
- **CA-007-16** — Com custo e taxas zero, o preço mínimo é R$ 0,00 e participações e margem são "não aplicáveis", sem erro.

## 10. Decisões confirmadas em 24/12/2026

1. Zero é aceito em custo por kg, manutenção e valor da hora.
2. O valor da hora só é exigido com tempo de trabalho.
3. Material com peso zero é aceito se outro tiver peso.
4. Todos os erros são devolvidos juntos, separando "não informado" de "inválido".
5. Com custo total zero, a participação é "não aplicável".
6. O motor avalia qualquer preço e indica prejuízo.
7. As participações exibidas não são ajustadas para somar 100,00%.
8. Custo e preço são etapas separadas; tempo em minutos inteiros; percentuais de 0 a 100; dízimas limpas antes do arredondamento; código em `src/features/pricing/domain/`.

## 11. Detalhes aprovados em 24/12/2026

1. Custo por kg é obrigatório em toda linha de material, mesmo com peso zero (§5).
2. Preço avaliado com mais de duas casas é arredondado, não recusado (RN-007-38).
3. Tempos de trabalho, embalagem, adicionais e reserva vazios são erro no motor; quem os inicia com zero ou com a sugestão é a tela da 008 (RN-007-40).
4. Um erro só nas condições de venda mantém o resultado do custo (RN-007-41).

Não há pendência de requisito.
