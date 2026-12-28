# Plano técnico — 007

As assinaturas abaixo são projeto, não código aplicado.

## 1. Estrutura

```text
src/
├── core/
│   ├── decimal.ts                 # altera: isDecimal
│   └── decimalMath.ts             # altera: subtrair e arredondar
└── features/pricing/domain/       # cria
    ├── entities.ts                # entradas, resultados e erros
    ├── validation.ts              # limites da spec §5
    ├── batchCost.ts               # custo do lote
    └── price.ts                   # preço mínimo, sugerido e avaliação
```

Cada arquivo com regra tem seu `*.test.ts` ao lado, e `referenceExample.test.ts` percorre a spec §7 inteira. `pricing` só importa de `core/` e o tipo `FixedFeeBasis` de `features/channels/domain`. Não há `data/` nem `presentation/`.

**Não se aplicam a esta spec:** banco, RLS, DTOs, TanStack Query, rotas, componentes, tradução de erros do Supabase e `ErrorBoundary`.

## 2. Aritmética

Acréscimos em `core/`, sem mudar as funções existentes:

```ts
// decimal.ts
/** Só dígitos, com sinal e ponto opcionais: recusa vazio, `NaN`, `Infinity` e `1e5`. */
export function isDecimal(text: string): text is Decimal;

// decimalMath.ts
export function subtractDecimals(a: Decimal, b: Decimal): Decimal;
/** Meio para cima. */
export function roundDecimal(value: Decimal, places: number): Decimal;
/** Sempre em direção ao infinito positivo. */
export function ceilDecimal(value: Decimal, places: number): Decimal;
```

**Precisão**

- `divideDecimals` usa 10 casas por padrão. O motor sempre passa **40**.
- Multiplicar antes de dividir, com uma só divisão por componente. Exemplo: energia é `watts × minutos × tarifa ÷ 60.000`.
- Depreciação é `valor × minutos ÷ (vida útil × 60)`. O motor não usa `depreciationPerHour`, que já vem arredondada.
- **Limpeza do resíduo (RN-007-35):** todo valor é arredondado para 20 casas antes de ir a centavos, de ser comparado com zero e de sair do motor. Sem isso, três parcelas de 2/3 somam `2,000…01`, e o preço mínimo sobe um centavo.

## 3. Tipos

```ts
export type BatchInput = {
  pieces: number | null;
  printMinutes: number | null;
  materials: readonly { weight: Decimal | null; costPerKg: Decimal | null }[];
  averagePower: Decimal | null;
  energyTariff: Decimal | null;
  printerPrice: Decimal | null;
  printerLifespanHours: Decimal | null;
  maintenanceCostPerHour: Decimal | null;
  preparationMinutes: number | null;
  finishingMinutes: number | null;
  assemblyMinutes: number | null;
  laborCostPerHour: Decimal | null;
  failureRate: Decimal | null;
  packagingPerPiece: Decimal | null;
  extraCosts: Decimal | null;
};

export type CostComponent =
  | 'material' | 'energy' | 'depreciation' | 'maintenance'
  | 'failureReserve' | 'labor' | 'packaging' | 'extras';

export type BatchCost = {
  /** `share` em 0–100; `null` é não aplicável. */
  components: Record<CostComponent, { amount: Decimal; share: Decimal | null }>;
  total: Decimal;
  unitCost: Decimal;
  energyKwh: Decimal;
  costPerGram: Decimal;
  costPerHour: Decimal;
};

export type SaleFees = {
  commission: Decimal | null;
  tax: Decimal | null;
  fixedFee: Decimal | null;
  fixedFeeBasis: FixedFeeBasis | null;
  unitsPerOrder: number | null;
};

export type PriceMode = 'markup' | 'margin';

export type SaleTerms = SaleFees & {
  priceMode: PriceMode | null;
  markup: Decimal | null;
  margin: Decimal | null;
};

export type PriceEvaluation = {
  price: Decimal;
  fees: Decimal;
  profit: Decimal;
  /** Em 0–100; `null` é não aplicável. */
  netMargin: Decimal | null;
  isLoss: boolean;
};

export type PriceQuote = { minimum: Decimal; suggested: PriceEvaluation };

export type IssueReason =
  | 'missing' | 'not_a_number' | 'negative' | 'not_positive' | 'not_integer' | 'limit_reached';

export type PricingIssue = { field: string; reason: IssueReason };

export type PricingResult<T> = { ok: true; value: T } | { ok: false; issues: PricingIssue[] };
```

- `field` é o nome da entrada; em material, `materials.0.weight`. No código, é uma união de literais, e não `string` solta.
- Inteiros (peças, minutos e unidades por pedido) são `number`, como nos cadastros. Decimais são texto (D34).
- A vida útil do cadastro é `number` inteiro; a 008 a converte para `Decimal`.

## 4. Funções

```ts
export function calculateBatchCost(input: BatchInput): PricingResult<BatchCost>;
export function quotePrice(unitCost: Decimal, terms: SaleTerms): PricingResult<PriceQuote>;
export function evaluatePrice(
  price: Decimal | null,
  unitCost: Decimal,
  fees: SaleFees,
): PricingResult<PriceEvaluation>;
```

- **Duas etapas (RF-007-06):** `quotePrice` recebe o `unitCost` sem arredondar. Ao comparar canais com embalagens diferentes, a 008 chama `calculateBatchCost` uma vez por canal, trocando só `packagingPerPiece`.
- **Preço sugerido:** limpa, arredonda para centavos e usa o maior entre ele e o mínimo (RN-007-34). `quotePrice` termina chamando a mesma regra de `evaluatePrice`, para não haver duas contas de lucro.
- **`isLoss`:** `profit < 0`, depois da limpeza.
- As funções não lançam erro para entrada inválida e não alteram a entrada.

## 5. Validação

| Situação | `field` | `reason` |
| --- | --- | --- |
| Valor obrigatório vazio | O próprio | `missing` |
| Texto que não é decimal; `NaN` ou infinito | O próprio | `not_a_number` |
| Menor que zero | O próprio | `negative` |
| Zero onde se exige maior que zero | O próprio | `not_positive` |
| Peças, minutos ou unidades com fração | O próprio | `not_integer` |
| Nenhuma linha de material | `materials` | `missing` |
| Todas as linhas válidas, mas sem peso | `materials` | `not_positive` |
| Falhas ≥ 100 | `failureRate` | `limit_reached` |
| Comissão + imposto ≥ 100 | `tax` | `limit_reached` |
| Comissão + imposto + margem ≥ 100 | `margin` | `limit_reached` |
| Tempo de trabalho > 0 sem valor da hora | `laborCostPerHour` | `missing` |
| Taxa fixa > 0 sem forma | `fixedFeeBasis` | `missing` |

- Cada campo tem no máximo um erro. Regras que somam campos só rodam quando todos eles são válidos.
- Se comissão + imposto já chegam a 100, o erro fica só em `tax`.
- `unitsPerOrder` só é lido na taxa por pedido; vazio vale 1. O percentual do modo não escolhido é ignorado.
- Só `missing` significa "não informado"; os demais são "inválido" (RN-007-39).

A 006 também recusa soma ≥ 100 no cadastro do canal. O motor repete a verificação porque a 008 permite ajustar as taxas em cada simulação.

## 6. Testes

Só testes unitários, em Vitest. pgTAP, MSW, Playwright e Docker não ganham casos: nada muda no banco nem na tela.

| Arquivo | Cobertura |
| --- | --- |
| `decimal.test.ts`, `decimalMath.test.ts` | `isDecimal`; subtração; arredondar e subir ao centavo, com valor exato, meio centavo, negativo e resultado zero sem sinal |
| `validation.test.ts` | Cada linha da §5, zeros aceitos (RN-007-32), ausências aceitas (RN-007-40) e vários erros juntos (CA-007-15) |
| `batchCost.test.ts` | Cada componente isolado, CA-007-02 a CA-007-05, CA-007-07, participações, custo zero e entrada não alterada |
| `price.test.ts` | Mínimo, markup, margem, taxas, CA-007-06, CA-007-10, CA-007-11 e CA-007-16 |
| `referenceExample.test.ts` | Tabelas da spec §7, do lote ao preço, com valores exibidos e exatos até 6 casas |

**Resíduo:** além do CA-007-12, há um caso com três componentes de 2/3: 20 min, 2.000 W a R$ 1,00/kWh, manutenção de R$ 2,00/h e impressora de R$ 2,00 com vida útil de 1 h. O mínimo é R$ 2,00. O CA-007-12 sozinho não prova a limpeza, porque nele os arredondamentos se compensam.

## 7. Decisões

A T001 registra em `architecture.md`.

| ID | Decisão | Motivo |
| --- | --- | --- |
| D50 | `features/pricing` tem só `domain/` e recebe os valores já escolhidos. | Simulações, produtos e vendas usam o mesmo cálculo sem depender de cadastros. |
| D51 | Divisões do motor com 40 casas; resíduo limpo em 20 antes de arredondar, comparar ou devolver. | Dízimas não criam nem escondem um centavo. |
| D52 | O motor devolve resultado ou lista de erros com campo e motivo, sem lançar exceção nem conter texto. | A tela mostra tudo o que falta corrigir e escolhe a mensagem. |

## 8. Riscos

- **Mudança futura de regra:** simulação, produto e venda dependem do motor. O exemplo de referência fica como teste de regressão, e os registros guardam retrato.
- **Diferença para a depreciação já exibida:** a tela de impressoras mostra a depreciação por hora com 10 casas; o motor calcula a da impressão sem esse arredondamento. A diferença não aparece em centavos.
- **Casas para gravação:** o motor devolve até 20 casas. A 008 define o tipo das colunas, com pelo menos 6 casas (RN-007-02).
- **Código ainda sem uso:** nenhuma tela chama o motor até a 008, portanto o defeito que os testes não pegarem só aparecerá nela.
