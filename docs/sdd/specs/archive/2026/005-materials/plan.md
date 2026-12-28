# 005 — Plano técnico

[Spec](spec.md) · [Tarefas](tasks.md) · Referência: `src/features/materials/` do repositório web. Nenhum pacote novo.

## 1. Estrutura

```text
lib/features/materials/
  domain/  material_type.dart, roll.dart, roll_rules.dart,
           material_type_repository.dart, roll_repository.dart
  data/    material_type_dto.dart, material_type_datasource.dart, material_type_repository_impl.dart,
           roll_dto.dart, roll_datasource.dart, roll_repository_impl.dart
  presentation/
           rolls/   list, detail, form, default_cost_dialog
           types/   list, detail, form, type_picker_sheet
           materials_area.dart        entrada em appAreas
```

## 2. Domínio

- `Roll`, `RollSummary`, `RollInput`, `RollFilters`, `RollSort`; `MaterialType`, `MaterialTypeSummary`, `MaterialTypeInput`, `MaterialTypeOption`. Detalhes trazem `RecordInfo`, da 001.
- `roll_rules.dart`, porte de `rollRules.ts`: `rollTotalCost`, `rollCostFor(roll, grams, {scale})`, `rollCostPerGram`, `rollCostPerKg`, `defaultCostFrom` (escala 6), `rollTitle` e `rollLabel`. Multiplica antes e divide por último: é o que faz 750 g custarem exatamente R$ 100,00.
- `RollRepository`: `list`, `find`, `create`, `update`, `archive`, `reactivate`, `remove`.
- `MaterialTypeRepository`: `list`, `options`, `find`, `create`, `update`, `setDefaultCost(target, cost)`, `remove`.

A 004 usa `MaterialTypeRepository.options`.

## 3. Consultas

| Uso | Consulta |
| --- | --- |
| Lista de rolos | `id, brand, color, net_weight_g::text, purchase_price::text, shipping_cost::text, purchase_date, created_at, is_archived, type:material_types(name)` |
| Detalhe do rolo | o mesmo, mais `notes, version, updated_at`, autoria e `type:material_types(id, name, version, default_cost_per_kg::text)` |
| Lista de tipos | `id, name, default_cost_per_kg::text, default_cost_updated_at` e as contagens da PM7 |
| Detalhe do tipo | o mesmo, mais `version, created_at, updated_at` e autoria |

- Busca em `search_text`, com `escapeSearch`. Ordens permitidas: `created_at`, `cost_per_gram` e `purchase_date`, com nulos no fim e `id` como desempate.
- `cost_per_gram` só ordena. A tela calcula com `roll_rules`.
- **PM7:** `active:filament_rolls(count), archived:filament_rolls(count)`, com filtro de `is_archived` em cada apelido. Textos: "3 rolos", "1 rolo arquivado", "Nenhum rolo". Se o servidor recusar, a linha mostra só a data, e a contagem vira pendência para o web. **Não** baixar os rolos para contar.

## 4. Gravação

- `insert` e `update` diretos, com decimais em texto, vazio em `null` e frete vazio em `'0'`. `update` filtra por `id` e `version`; zero linhas passa pela conferência da 001.
- `setDefaultCost` altera só `default_cost_per_kg`, com a versão do **tipo** lida no detalhe do rolo. Conflito: reler o rolo e mostrar a confirmação de novo, com o valor atual.
- `23503`: `missingReference` ao gravar rolo, ligado ao campo Tipo, com nova leitura das opções; `inUse` ao excluir.
- Toda gravação confirmada publica em `RecordChanges`: `roll` ou `materialType`. O detalhe do rolo e a lista de rolos também escutam `materialType`, por causa do nome e do custo padrão.
- Exclusão filtra só por `id`, como no web.

## 5. Telas

- `RollListCubit` e `MaterialTypeListCubit` sobre `PagedListCubit`. `CfSegmented` alterna `/materials` e `/materials/types` sem empilhar, e cada visão guarda o próprio estado.
- `RollFormCubit` e `MaterialTypeFormCubit` sobre `RecordFormCubit`. `RollFormCubit` carrega os tipos antes de abrir e calcula os três custos a cada mudança; valor inválido dá `—`.
- Duplicar lê o original por `?from=`; `id` inválido ou inexistente abre "registro não existe mais".
- `TypePickerSheet` devolve o tipo escolhido. A criação usa o mesmo repositório; nome repetido aparece no campo da folha, que não fecha. A sugestão ao lado do erro é escolher o existente, pela lista.
- `RollDetailCubit` cuida de arquivar, reativar, excluir e custo padrão. Uma ação por vez.
- O leitor de tela anuncia os custos após 1 s sem digitar, e não a cada tecla.

## 6. Testes

| Prova | Tipo |
| --- | --- |
| `roll_rules` com os casos de `rollRules.test.ts`; mapeamento; validações com relógio fixo e fuso trocado | unitário |
| Cubits: carga, conflito, excluído, tipo que sumiu, custo padrão com conflito | bloc |
| Cada tela, em 360 px com fonte em 200%; mensagens da §6 | widget |
| Listar, filtrar, ordenar, gravar, conflito, `23503`, PM7, `133.333333` | contrato |
| Conferência cruzada com o web, modo avião e leitor de tela | manual |

Rolo em uso, no contrato: criar uma simulação com o rolo por `create_simulation`, tentar excluir e remover a simulação no fim.

## 7. Riscos

| Risco | Resposta |
| --- | --- |
| Três custos não cabem em 360 px com fonte ampliada | `CfSummaryBar` quebra em linhas; conferido em teste. |
| Teclado e resumo ocupam a tela | Com o teclado aberto, o resumo usa a forma compacta. |
| Tipo criado e rolo descartado surpreende | A folha avisa: "O tipo fica salvo mesmo se você não salvar o rolo." |
