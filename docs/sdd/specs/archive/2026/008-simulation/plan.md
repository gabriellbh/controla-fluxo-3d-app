# 008 — Plano técnico

[Spec](spec.md) · [Tarefas](tasks.md) · Referência: `src/features/simulations/` do repositório web. Nenhum pacote novo.

## 1. Estrutura

```text
lib/features/simulations/
  domain/        simulation.dart      rascunho, fontes, cálculo, retrato, resumo
                 simulate.dart        sugeridos + ajustados → motor
                 compare_channels.dart, snapshot.dart, initial_draft.dart
                 load_sources.dart    caso de uso (DA1): cinco repositórios
                 simulation_repository.dart
  data/          costing_dto.dart, simulation_dto.dart, simulation_datasource.dart,
                 simulation_repository_impl.dart, draft_codec.dart
  presentation/  form/, result/, channels/, price_test/, list/, detail/,
                 issue_texts.dart, simulations_area.dart
```

`simulations` usa `printers`, `materials`, `channels`, `settings` e `pricing`; nenhuma a conhece. `costing_dto.dart` é separado porque a M010 grava as mesmas colunas.

## 2. Domínio

- **`simulate`**, porte de `simulate.ts`: escolhe os valores e chama `suggestPower`, `resolveMaintenance`, `rollCostPerKg` (40 casas), `calculateBatchCost` e `quotePrice`. Nenhuma conta é feita aqui (RN-M007-05). Mantém "uma pendência por causa".
- **`Adjustment<T>`**: `null` segue a sugestão; presente, vale o valor, inclusive vazio. Tipo próprio, porque `T?` não distingue os dois casos.
- **`compareChannels`** e **`withChannel`**, sem os parâmetros de valores salvos, que são da M009. O desfazer guarda o rascunho anterior à troca.
- **`toSnapshot`**: `null` com pendência.
- **`initialDraft(sources, last)`**: padrões e a RN-M008-07.
- `suggestPower` entra em `printer_rules.dart`, que a 004 deixou para esta spec.

`simulate` devolve um `Calculation` completo a cada alteração; a tela não guarda resultado próprio.

## 3. Dados

**Consultas novas nas features donas**, só não arquivados e sem paginação na tela:

| Método | Devolve |
| --- | --- |
| `PrinterRepository.listActive()` | `PrinterOption`: o que o cálculo usa, as potências por tipo e se é a padrão |
| `MaterialTypeRepository.listWithCosts()` | tipos com o custo padrão |
| `RollRepository.listActive()` | `RollOption`, mais recentes primeiro |
| `ChannelRepository.listActive()` | `ChannelSummary` |

O PostgREST limita cada resposta, em geral a 1.000 linhas. As quatro leem em blocos, por `id`, até acabar: um rolo não some da escolha.

**Simulações**

| Ação | Como |
| --- | --- |
| Lista | `id, name, created_at, status, printer_name, sales_channel_name, pieces, unit_cost::text, suggested_price::text, net_margin_percent::text`; `created_at` decrescente e `id` |
| Detalhe | todas as colunas, as 32 decimais com `::text`, `recordColumns` e `materials:simulation_materials(…)`, ordenados por posição |
| Última simulação | a mais recente, só com o primeiro material |
| Criar | `create_simulation(p_simulation, p_materials)`, decimais em texto |
| Aprovar | direto, `status: 'approved'`, por `id` e `version` |

- A participação é a única coisa derivada no detalhe, com `componentShare`.
- `adjusted_fields` desconhecido é ignorado na leitura (contrato, §Compatibilidade).
- `23503` ao criar é `missingReference`: relê as fontes, e o item que sumiu vira pendência.
- **`roll_label`** é gravado pelo aplicativo: o texto de `rollLabel` precisa ser idêntico ao do web, conferido por teste.

## 4. Formulário

`SimulationFormCubit`, próprio, sobre `RecordFormCubit<SimulationValues>`:

```text
SimulationFormState { form, sources, sourcesStatus, calculation, channelUndo?, openSections }
```

- **Leitura ao digitar:** campo inválido chega ao domínio como `null`, e a mensagem do campo substitui a do motor na lista de pendências.
- **Sugestão exibida não é ajuste:** o controlador mostra a sugestão, e ganhar ou perder o foco sem digitar não cria `Adjustment`. A sugestão nova só troca o texto se o campo não estiver ajustado.
- **Salvar:** o toque fixa o `SimulationSnapshot` já calculado, e é esse objeto que vai ao repositório (CA-M008-14). Com pendência, nada é enviado e a folha da lista abre.
- **Seções:** fechada, `CfAccordionSection` desmonta os campos. Controladores e `FocusNode` ficam na página; levar a um campo abre a seção, espera o quadro, rola e foca.
- **Anúncio:** temporizador de 1 s, cancelado a cada alteração, com `SemanticsService`.

**`RecordFormScaffold`** ganha três pontos opcionais, com o comportamento atual como padrão: ação ao sair (`onLeave`), rodapé com mais de um botão (`actions`) e conteúdo sem o recuo lateral, para as seções. Os formulários da 004 à 006 não mudam.

**Fontes:** `LoadSources` lê tudo em paralelo. A primeira leitura abre o formulário inteiro ou mostra erro. As seguintes acontecem por `RecordChanges` das cinco entidades e na volta de um atalho; a falha mantém as anteriores, com aviso.

## 5. Atalhos

| Pendência | Abre |
| --- | --- |
| tarifa, manutenção geral, valor da hora | `/settings/…?focus=` (006) |
| valor, vida útil, potência da impressora | `/printers/:id/edit?focus=` (004) |
| tipo sem custo padrão | `/materials/types/:id/edit` |
| novo rolo | `/materials/new` |
| canal não configurado | `/settings/channels/:id/edit?focus=commission` |

**PM8 — a verificar na T001:** `context.push` de um formulário que pertence à aba "Mais", com outro formulário de Simulações aberto no navegador raiz, volta ao primeiro com o estado intacto. Se não, os atalhos abrem o mesmo widget por uma rota no navegador raiz, sem mudar os formulários.

## 6. Rascunho

- `draft_codec.dart` converte `SimulationValues` em JSON: textos **como digitados**, `id` das escolhas, ajustes, seção aberta, `savedAt` e o rótulo dos materiais, para a folha de retomada não depender de rede. Tem versão própria; desconhecida é descartada.
- Gravação 800 ms depois da última alteração e ao ir para segundo plano, só com o formulário alterado. `FileDraftStore` já enfileira e grava por arquivo temporário.
- Apagado depois da gravação confirmada, ao descartar e ao começar do zero. A saída da conta já apaga (002).
- Depois de salvar ou descartar, nenhuma gravação atrasada recria o arquivo: o temporizador é cancelado, e a exclusão vai para o fim da fila.
- `openNewSimulation(context)` é a única porta para `/simulations/new`: confere o rascunho e mostra a folha. A M012 usa a mesma.

## 7. Telas

- **Resultado** (`result/`): recebe `BatchCost` e `PriceQuote`; serve ao formulário e ao detalhe. Usa `CfPriceRuler`, `CfCostBars` e `CfKeyValue`.
- **Testar preço:** `evaluatePrice` com as taxas que valem. Estado local; não altera o formulário nem o rascunho.
- **Comparar canais:** calculado ao abrir, com `compareChannels`.
- **Área:** `simulationsArea` é a primeira de `appAreas`, com `AreaPlace.tab`. A barra inferior aparece pela primeira vez no aplicativo real, e `/` passa a levar a Simulações.

## 8. Testes

| Prova | Tipo |
| --- | --- |
| `simulate`, `compareChannels`, `snapshot` e `suggestPower`, com os casos do web; `initialDraft`; textos de pendência; mapper; ida e volta do rascunho | unitário |
| Cubit: ajuste e volta, sugestão que muda, troca de canal e desfazer, releitura, envio com fonte mudando, cada resultado | bloc |
| Formulário, foco em seção fechada, folha de material, salvar sem nome, sair, retomar, anúncio, 360 px com fonte em 200% | widget |
| `create_simulation` com o exemplo da 007, colunas iguais às do mapper do web, item inexistente, aprovar, conflito, cadastro em uso | contrato |
| CA-M008-02 e 07 com o web aberto; CA-M008-09 encerrando o processo; leitor de tela | manual |

Para o CA-M008-02, o contrato grava o exemplo da 007 e compara todas as colunas com `test/fixtures/web_simulation.json`, copiado de uma simulação feita no web, no banco local.

## 9. Decisões

Registradas em [`architecture.md`](../../../../project/architecture.md) em 28/12/2026.

| ID | Decisão | Motivo |
| --- | --- | --- |
| DA16 | Lista para escolha lê em blocos até acabar. | O limite do PostgREST cortaria em silêncio. |
| DA17 | Rascunho guarda o texto digitado e tem versão própria. | Um campo pela metade também volta, e o formato muda sem quebrar a abertura. |

## 10. Riscos

| Risco | Resposta |
| --- | --- |
| Empilhar formulários de abas diferentes | PM8, na primeira tarefa |
| Calcular a cada tecla atrasa a digitação | O CA-M007-05 mede o motor; aqui, a comparação de canais só roda ao abrir a tela dela |
| Tela grande, com muitas fontes de mudança | Cálculo e pendências no domínio, testados sem tela; tarefas por seção |
| Dado de negócio no rascunho, em texto | Área privada, sem backup do sistema (DA12), apagado na saída (DM8) |
