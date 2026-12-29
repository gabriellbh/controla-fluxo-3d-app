# 009 — Plano técnico

[Spec](spec.md) · [Tarefas](tasks.md) · Referência: `src/features/simulations/` do repositório web. Nenhum pacote novo e nenhum pedido ao banco: `update_simulation` e as permissões já existem.

## 1. Ideia central

A do web (D60 e D61): uma camada de **valores salvos** sobre os cadastros atuais, antes do mesmo cálculo.

```text
cadastros atuais ─┐
                  ├─► withSaved ─► simulate ─► keepSavedResult ─► tela e gravação
valores salvos ───┘
```

Valor presente na camada vence; `null` usa o cadastro. Simulação nova não tem camada, e o comportamento da 008 não muda.

## 2. Estrutura

```text
lib/features/simulations/
  domain/        saved_values.dart, keep_saved_result.dart, parameter_update.dart,
                 compare_simulations.dart, copy_name.dart, simulation_filters.dart   criar
                 simulation.dart, simulate.dart, compare_channels.dart,
                 snapshot.dart, simulation_repository.dart                          alterar
  data/          datasource e repositório                                           alterar
  presentation/  list/ (filtros, ordem, seleção), detail/, form/                    alterar
                 update/, compare/, newer_rules_page.dart                           criar
lib/core/sao_paulo.dart        limites de um dia
lib/features/{printers,channels}/   listOptions(), com arquivados
```

## 3. Domínio

Portes diretos, cada um com os casos de teste do web:

| Arquivo | O que não pode se perder |
| --- | --- |
| `saved_values.dart` | Campo ajustado ao salvar entra no rascunho como ajuste e fica `null` na camada. A potência salva só vale com o mesmo conjunto de tipos. A linha salva só vale com o mesmo tipo e rolo |
| `keep_saved_result.dart` | Compara por valor, não por texto: `10` e `10.00` são iguais. Ignora o valor da hora sem trabalho, a margem no markup e a forma da taxa sem taxa |
| `parameter_update.dart` | O plano mostrado é o aplicado. Parâmetro sem valor atual mantém o salvo e é informado |
| `compare_simulations.dart` | Diferença e destaque partem dos valores com duas casas, os que aparecem |
| `copy_name.dart` | 150 caracteres com o sufixo |

- `MaterialDraft` ganha `savedLine`, `Calculation` ganha `kept` e `withChannel` passa a receber a camada, como no web.
- **`copyName`:** o JavaScript conta em UTF-16, como `String.length` do Dart, mas o banco conta caracteres. O corte não pode partir um emoji ao meio: cortar por `runes`.
- `compareSimulations` devolve as linhas do web. As duas do design são montadas na tela: "Custo do lote" com a mesma função de diferença, "Material" como texto.

## 4. Dados

```dart
Future<PageResult<SimulationSummary>> list(ListQuery<SimulationFilters> query);
Future<List<Simulation>> findMany(List<String> ids);   // na ordem pedida, sem as inexistentes
Future<String> update(RecordTarget target, SimulationSnapshot snapshot);
Future<void> setStatus(RecordTarget target, SimulationStatus status);  // substitui approve
Future<void> remove(String id);
```

| Ação | Como |
| --- | --- |
| Busca | `ilike` em `name`, com o escape já usado nas outras listas |
| Tipo de material | `material:simulation_materials!inner(position)` só com esse filtro, e `eq('material.material_type_id', …)` |
| Período | `created_at >=` início do primeiro dia e `<` início do dia seguinte ao último, em São Paulo |
| Ordem | coluna da opção, nulos no fim e `id` |
| Editar | `update_simulation(p_id, p_version, p_simulation, p_materials)`, com o mapper da criação |
| Situação | direto, por `id` e `version` |
| Excluir | direto, por `id`; zero linhas é `notFound` |

`CF001` e zero linhas são conflito; `CF002` é excluída. `listOptions()` lê em blocos (DA16) e devolve nome e se está arquivado.

## 5. Formulário

- `SimulationFormCubit` recebe o modo: `newSimulation`, `copy(original)` ou `edit(original)`. Com original, aplica a camada e `keepSavedResult`; as seções continuam lendo as fontes efetivas.
- A abertura relê a simulação e os cadastros. Depois disso, só "Recarregar", no conflito, troca os valores.
- A camada faz parte do estado, junto dos valores: aplicar os parâmetros marca o formulário como alterado.
- `DraftStore` só é usado no modo `newSimulation`. `/simulations/new?from=` não passa por `openNewSimulation`.
- Item arquivado aparece na escolha só da linha ou do campo que o salvou, com a marca "arquivado".

## 6. Telas

- **Detalhe:** lê a simulação e, à parte, as fontes; com as duas, `planUpdate` diz se há aviso. Falha nas fontes esconde o aviso e o item do menu.
- **Atualizar parâmetros:** tela cheia que devolve o plano aplicado ou nada. Pelo detalhe, `/simulations/:id/edit?update=1` abre o formulário já com ela por cima; cancelar volta ao detalhe. Se as fontes mudarem com a tela aberta, os valores são refeitos antes de "Aplicar".
- **Comparar canais no detalhe:** a mesma tela da 008. A linha do canal salvo mostra o resultado salvo; as outras, `compareChannels` com a camada. A escolha abre `/simulations/:id/edit?channel=<id>`.
- **Regras mais novas:** `/simulations/:id/edit`, `?from=` e as telas de teste e de canais conferem `canRecalculate` no destino, não só no botão.
- **Lista:** `PagedListCubit` com `SimulationFilters`; a ordem não conta como filtro. A seleção é um cubit próprio da página, com `id` e ordem de escolha, independente dos itens carregados.
- **Comparação:** cabeçalho e rótulos fixos, com um só controlador de rolagem horizontal. Lê os `ids` do endereço; repetidos e inválidos são ignorados. Cada célula tem rótulo próprio para o leitor de tela: linha, simulação, valor, diferença e destaque.
- Rotas: `compare` e `new` são declaradas antes de `:id`.

## 7. Testes

| Prova | Tipo |
| --- | --- |
| Os casos do web para os cinco arquivos do §3; `copyName` com emoji no corte; limites do dia; textos das diferenças | unitário |
| Cubit: três modos, troca e volta ao original, aplicar e cancelar, conflito e recarregar, rascunho intocado | bloc |
| Filtros, ordem, seleção entre buscas, limite de 4, menu por situação, aviso, substitutos, regras mais novas por endereço, comparação em 360 px com fonte em 200% | widget |
| Total com `!inner` e dois materiais iguais, além do fim da lista; virada do dia; `update_simulation` com todas as colunas, situação ignorada, `CF001` e `CF002`; excluir | contrato |
| CA-M009-01, 05, 06 e 07 com o web aberto; leitor de tela | manual |

Os testes da 008 passam sem mudança de verificação: é a prova de que a camada não afeta a criação.

## 8. Decisão

Registrada em [`architecture.md`](../../../../project/architecture.md) em 28/12/2026.

| ID | Decisão | Motivo |
| --- | --- | --- |
| DA18 | Tela que recalcula um registro salvo confere a versão das regras no próprio destino. | Um atalho ou endereço direto não pode contornar o bloqueio do botão. |

## 9. Riscos

| Risco | Resposta |
| --- | --- |
| Regressão no formulário da 008 | A camada entra primeiro no domínio, com os testes da 008 rodando |
| O filtro com `!inner` contar errado pelo cliente Dart | O contrato prova na T004, antes da tela |
| Detalhe mais lento por ler os cadastros | As fontes vêm à parte; o detalhe não espera |
| Aviso sem mudança de cadastro, porque o peso mudou o tipo principal | Aceito no web; nada muda sem confirmação |
