# 004 — Plano técnico

[Spec](spec.md) · [Tarefas](tasks.md) · Referência: `src/features/printers/` do repositório web. Nenhum pacote novo.

## 1. Estrutura

```text
lib/features/printers/
  domain/        printer.dart, printer_rules.dart, printer_repository.dart
  data/          printer_dto.dart, printer_datasource.dart, printer_repository_impl.dart
  presentation/  list/, detail/, form/, printers_area.dart
```

Usa `MaterialTypeRepository.options`, da 005. `materials` não conhece `printers`.

## 2. Domínio

- `Printer`, `PrinterSummary`, `PrinterInput`, `MaterialPower`, `PrinterFilters`, `PrinterSort`.
- `printer_rules.dart`, porte de `printerRules.ts`: `missingForSimulation`, `depreciationPerHour` e `isMaxPowerValid`. `suggestPower` fica para a M008, que é quem usa.
- `PrinterRepository`: `list`, `find`, `create`, `update`, `setDefault`, `archive`, `reactivate`, `remove`, `countIncomplete`.

## 3. Consultas

| Uso | Consulta |
| --- | --- |
| Lista | `id, name, manufacturer, model, purchase_price::text, lifespan_hours, default_power_w::text, is_default, is_archived` |
| Detalhe | o mesmo, mais `max_power_w::text, standby_power_w::text, maintenance_cost_per_hour::text, notes, has_estimated_power, version, created_at, updated_at`, autoria e `powers:printer_material_powers(material_type_id, power_w::text, material:material_types(name))` |
| Incompletas | contagem exata, sem linhas, com `is_complete = false` e `is_archived = false` |

Busca em `search_text`; filtros por `is_complete` e `is_archived`; ordem por `name` ou `default_power_w`, com nulos no fim e `id` como desempate.

## 4. Gravação

| Ação | Como |
| --- | --- |
| Criar, editar | `create_printer`, `update_printer`. **Todos** os parâmetros são enviados: omitido significa vazio. `p_material_powers` leva só os preenchidos, com a potência em texto |
| Definir padrão | `set_default_printer(p_id, p_version)` |
| Arquivar | direto, com versão: `is_archived: true, is_default: false`. O banco recusa padrão arquivada |
| Reativar | direto, com versão: `is_archived: false` |
| Excluir | direto, por `id`, como no web |

- Erros: `23505` vai ao campo Nome, no formulário, e à mensagem própria ao reativar. `23503` ao gravar é tipo que sumiu; ao excluir, em uso.
- **Tipo que sumiu:** o banco não diz qual. O formulário relê os tipos e compara com as potências preenchidas; o que falta é citado pelo nome da abertura.
- Trocar a padrão altera duas impressoras. `RecordChanges` publica `printer` sem `id`, e quem mostra qualquer impressora relê.
- Mudança em `materialType` faz o detalhe reler.

## 5. Telas

- `PrinterListCubit`, `PrinterDetailCubit` e `PrinterFormCubit` sobre as bases da 003.
- O formulário lê impressora e tipos juntos e só abre com os dois.
- `?focus=` aceita `purchasePrice`, `lifespanHours` e `defaultPower`; outro valor é ignorado. A tela rola até o campo antes de dar o foco. A M008 reutiliza o parâmetro.
- A máxima é validada contra todas as médias a cada envio e, depois do primeiro erro, a cada mudança em qualquer potência.
- Campos de potência em duas colunas, que viram uma com fonte ampliada.
- `IncompletePrintersCubit` alimenta a linha de "Mais" e escuta `RecordChanges`. Falha não mostra erro: volta ao texto fixo.

## 6. Testes

| Prova | Tipo |
| --- | --- |
| `printer_rules` com os casos de `printerRules.test.ts`; mapeamento; parâmetros vazios enviados | unitário |
| Cubits: conflito, excluída, tipo que sumiu, nome repetido nas duas situações, troca de padrão | bloc |
| Telas, foco inicial, 360 px com fonte em 200%, mensagens da §6 | widget |
| Funções do banco, filtros, padrão única, estimativas, `23503` nos dois casos | contrato |
| Conferência cruzada com o web e leitor de tela | manual |

Os testes de contrato que mexem na padrão guardam a atual e a restauram no fim. Impressora em uso: criar uma simulação por `create_simulation`, tentar excluir e remover a simulação.

## 7. Riscos

| Risco | Resposta |
| --- | --- |
| O banco recusa a máxima com `23514`, sem código no contrato | A tela valida antes. Se chegar, é `unknown`, com o digitado mantido. |
| Muitos tipos alongam o formulário | A potência por material fica depois da padrão e da máxima, e os outros campos vêm antes dela. |
| Dois aparelhos trocam a padrão ao mesmo tempo | A função do banco serializa; o segundo recebe conflito ou assume, conforme a versão. |
