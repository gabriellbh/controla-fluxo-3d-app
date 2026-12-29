# 007 — Plano técnico

[Spec](spec.md) · [Tarefas](tasks.md) · Referência: `src/core/decimalMath.ts` e `src/features/pricing/domain/` do repositório web. Nenhum pacote novo.

## 1. Estrutura

```text
lib/core/decimal_math.dart            altera: 60 dígitos significativos
lib/features/pricing/domain/
  pricing.dart          entradas, resultados e erros
  precision.dart        divide (40), clean (20), cleanPrice (12)
  validation.dart       leitor que acumula erros
  batch_cost.dart       custo do lote e funções de apoio
  price.dart            mínimo, sugerido e avaliação
  allocate.dart         rateio
  sale.dart             venda, margem efetiva e desconto equivalente
  rules_version.dart    versão e regra de recálculo
test/fixtures/pricing/  vetores
test/features/pricing/
```

`pricing` só importa `core/` e `FixedFeeBasis`, de `features/channels/domain/channel.dart` (006). Sem `data/` nem `presentation/` (D50).

## 2. Aritmética

`decimal_math.dart` ganha um passo interno que arredonda para 60 dígitos significativos, meio para longe do zero:

| Função | Onde o passo entra |
| --- | --- |
| soma, subtração, multiplicação | no resultado |
| divisão | no quociente, **antes** de arredondar para a escala pedida: dois arredondamentos, como no web |
| quociente inteiro e resto | em cada um |
| comparação, `roundDecimal`, `ceilDecimal` | não entra: o web também não limita |

O passo só atua quando há mais de 60 dígitos; nos demais casos, o caminho atual não muda.

## 3. Formato dos vetores

Um arquivo por grupo da §6 da spec, em `test/fixtures/pricing/`: `arithmetic`, `precision`, `batch`, `price`, `sale`, `support` e `random`, todos `.jsonl`.

```text
linha 1: {"rulesVersion":1,"commit":"<sha>","seed":<n>,"cases":<total>}
demais:  {"fn":"quotePrice","args":[…],"out":{…}}
```

- Decimal é texto; inteiro é número; ausente é `null`. As chaves são as do web.
- `out` é o valor devolvido pela função, inclusive `{"ok":false,"issues":[…]}`.
- Uma linha por caso mantém o diff legível e a leitura barata. Os casos aleatórios de venda têm no máximo 8 itens, para limitar o tamanho; o de 100 itens é fixo.
- O teste confere se a quantidade de linhas é a do cabeçalho: arquivo cortado não passa.

O leitor dos vetores fica em `test/`. O motor não lê JSON.

## 4. Tipos

```dart
sealed class PricingResult<T, F>            // PricingOk(value) | PricingFailed(issues)
typedef PricingIssue<F> = ({F field, IssueReason reason});
enum IssueReason { missing, negative, notPositive, limitReached, aboveGross }
```

- Os campos são tipos fechados, com índice quando são de uma linha (`MaterialWeight(2)`, `ItemQuantity(0)`), para a M008 e a M011 tratarem todos sem comparar texto. O teste os converte para o nome do web (`materials.2.weight`).
- Entradas com `final class` ou record de campos nulos, como nas outras features. Sem `freezed`: não há JSON nem cópia parcial.
- `CostComponent` é `enum`, na ordem do web, que é também a da soma.

## 5. Pontos de atenção no porte

| Web | Em Dart |
| --- | --- |
| `sort` estável em `allocate` | `List.sort` não é estável: comparar a fração e, em empate, a posição |
| `items.slice(0, 100)` antes de validar | manter: os itens além de 100 não geram erros próprios |
| Erros na ordem em que os campos são lidos | manter a ordem; o vetor compara a lista inteira |
| `limit_reached` em `failureRate` junto de outros erros | um erro por campo; a soma só roda com os campos válidos |
| `laborCostPerHour` vazio sem tempo de trabalho | vale zero; preenchido, é sempre validado |
| `unitsPerOrder` vazio ou taxa por unidade | vale 1 |
| Desconto, embalagem extra e frete vazios | valem zero; comissão, imposto e taxa vazios são erro |
| `isLoss` da venda | sem limpeza, porque o lucro já está em centavos |

`canRecalculate(int savedVersion) => savedVersion <= pricingRulesVersion`.

## 6. Testes

| Prova | Tipo |
| --- | --- |
| `decimal_math`: 60 dígitos, dois arredondamentos na divisão, negativos, zero sem sinal | unitário |
| Casos dos testes do web: `validation`, `batchCost`, `price`, `referenceExample`, `sale`, `allocate` | unitário |
| Todos os vetores, com cabeçalho e contagem | unitário |
| Domínio sem Flutter: `package:test`, se já vier com `flutter_test`, ou conferência dos `import` | unitário |
| 16 ms: `tool/pricing_benchmark.dart`, com `flutter run --profile -t` | manual, em aparelho |
| Mudar 60, 40, 20 e 12, um por vez, e registrar qual teste falhou | manual |

Em falha, o teste mostra a função, o número da linha, o esperado e o obtido, e para nas 10 primeiras.

## 7. Decisões

Registrada em [`architecture.md`](../../../../project/architecture.md) em 28/12/2026.

| ID | Decisão | Motivo |
| --- | --- | --- |
| DA15 | A aritmética de `core/` guarda 60 dígitos significativos, como o `decimal.js` do web. | Os dois sistemas gravam o mesmo número; ser mais exato também seria divergir. |

## 8. Riscos

| Risco | Resposta |
| --- | --- |
| Os vetores dependem do repositório web | T001 a T005 andam com os testes do web; só a T006 espera. A M008 não começa sem a T006 concluída. |
| O motor web muda, e os vetores daqui ficam velhos | O commit de origem está no arquivo, e a versão é conferida. Mudança de fórmula sem aumentar a versão só é percebida ao gerar de novo. |
| `BigInt` e frações lentos em aparelho intermediário | Medir na T007. Se passar de 16 ms, trocar a representação interna de `decimal_math`, com os mesmos vetores como prova. |
| Fixtures grandes no Git | Limite de 8 MB no total; acima disso, reduzir os itens dos casos aleatórios, não a quantidade. |
