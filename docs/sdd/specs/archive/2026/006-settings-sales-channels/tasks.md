# 006 — Tarefas

**Status:** `completed` · **Arquivada em:** 28/12/2026

[Spec](spec.md) · [Plano](plan.md) · Branch `feat/006-settings-sales-channels` · Um commit por tarefa

Situações: *Pendente*, *Em andamento*, *Bloqueada*, *Concluída*. Ao concluir, registrar arquivos, comandos e resultados reais abaixo da tarefa.

**Branch de origem:** `main`, decidido pelo usuário em 28/12/2026 só para esta spec. A constituição manda `develop`, que está em um commit diferente da `main`, onde entraram a 004 e a 005.

## T001 — Domínio dos canais
**Situação:** Concluída · **Depende de:** — · **Cobre:** RN-006-03, CA-M006-02 · **Plano:** §2
- Entidades, filtros, regras e interface do repositório.
- **Pronto quando:** os casos de `channelRules.test.ts` do web passam, e `domain/` não importa Flutter nem Supabase.
- **Commit:** `feat(channels): cria domínio dos canais [T001]`
- **Registro (28/12/2026):** `lib/features/channels/domain/` (3 arquivos) e `test/features/channels/channel_rules_test.dart`. `dart format`, `flutter analyze` sem avisos; `flutter test test/features/channels test/architecture`: 33 verdes.

## T002 — Dados dos canais
**Situação:** Concluída · **Depende de:** T001 · **Cobre:** CA-M006-04, CA-M006-09, CA-M006-10 · **Plano:** §3, §4
- **Pronto quando:** o contrato cobre criar, editar, busca, filtros, conflito, inexistente, padrão único, arquivar o padrão, nome repetido ao salvar e ao reativar, taxas zero que configuram, forma ausente recusada, contagens e em uso.
- **Commit:** `feat(channels): lê e grava canais [T002]`
- **Registro (28/12/2026):** `lib/features/channels/data/` (3 arquivos), `test/contract/channel_contract_test.dart`; `createSimulation` aceita o canal. `flutter analyze` sem avisos; `flutter test --tags contract test/contract/channel_contract_test.dart` no Supabase local: 9 verdes.

## T003 — Lista de canais
**Situação:** Concluída · **Depende de:** T002 · **Cobre:** RF-M006-05 · **Plano:** §5
- **Pronto quando:** os testes cobrem configurado, sem taxas, não configurado, padrão, arquivado, vazia, busca, filtro e erro.
- **Commit:** `feat(channels): lista canais [T003]`
- **Registro (28/12/2026):** `lib/features/channels/presentation/` (rotas, lista, filtro, textos), fakes e `channel_list_test.dart`. `flutter analyze` sem avisos; `flutter test test/features/channels test/architecture`: 37 verdes.

## T004 — Formulário do canal
**Situação:** Concluída · **Depende de:** T002 · **Cobre:** RF-M006-06, CA-M006-02, CA-M006-10 · **Plano:** §5
- Inclui `CfPercentBar` e, se preciso, `CfOptionCard`, com exemplos na galeria.
- **Pronto quando:** a soma muda a cada tecla, `?focus=commission` leva ao campo, e cada mensagem da §6 da spec aparece no lugar certo.
- **Commit:** `feat(channels): cria formulário do canal [T004]`
- **Registro (28/12/2026):** `presentation/form/`, `CfPercentBar`, `CfOptionCard`, galeria e `channel_form_test.dart`. Desvio: no iOS os percentuais ficam em duas colunas e a margem abaixo, porque o botão "Avançar" (RF-M003-17) não cabe em um terço de 360 px. `flutter analyze` sem avisos; `flutter test test/features/channels test/architecture test/app test/shared`: 209 verdes.

## T005 — Detalhe e ações do canal
**Situação:** Concluída · **Depende de:** T003, T004 · **Cobre:** RF-M006-07, CA-M006-09 · **Plano:** §4, §5
- **Pronto quando:** os testes cobrem definir padrão, arquivar e excluir com o aviso do padrão, reativar com nome repetido, recusa por uso com e sem "Arquivar canal" e "Definir como padrão" ausente quando não se aplica.
- **Commit:** `feat(channels): cria detalhe e ações do canal [T005]`
- **Registro (28/12/2026):** `presentation/detail/` e `channel_detail_test.dart`. Acrescentado, como no detalhe da impressora: aviso com "Configurar canal" no canal não configurado. `flutter analyze` sem avisos; `flutter test test/features/channels test/architecture`: 55 verdes.

## T006 — Domínio e dados dos parâmetros
**Situação:** Concluída · **Depende de:** — · **Cobre:** RN-006-01, 02, 09, 10, 11, CA-M006-01, CA-M006-03, CA-M006-05 · **Plano:** §2 a §4
- **Pronto quando:** os casos de `settingsRules.test.ts` do web passam, e o contrato prova que cada categoria grava só as próprias colunas, que a segunda gravação com versão antiga é conflito e que trocar o modo mantém os valores do outro.
- **Commit:** `feat(settings): lê e grava parâmetros gerais [T006]`
- **Registro (28/12/2026):** `lib/features/settings/{domain,data}/`, `settings_rules_test.dart` e `settings_contract_test.dart`. `flutter analyze` sem avisos; `flutter test test/features/settings test/architecture`: 47 verdes; contrato no Supabase local: 4 verdes.

## T007 — Formulários de categoria
**Situação:** Concluída · **Depende de:** T006 · **Cobre:** RF-M006-03, RF-M006-04, CA-M006-01, 05, 07 · **Plano:** §5
- **Pronto quando:** os testes cobrem as quatro transições da data sugerida, trocar o modo duas vezes sem perder o digitado, o par orçamento e horas, o conflito com "Recarregar" e o foco inicial.
- **Commit:** `feat(settings): cria formulários dos parâmetros [T007]`
- **Registro (28/12/2026):** `settings_area.dart` (rotas), `category_form.dart`, quatro formulários, fakes e `category_forms_test.dart`; `DateField` ganhou `clearable`. `flutter analyze` sem avisos; `flutter test test/features/settings test/architecture test/shared`: 179 verdes.

## T008 — Resumo, pendências e "Mais"
**Situação:** Concluída · **Depende de:** T003, T005, T007 · **Cobre:** RF-M006-01, 02, 09, 10, RN-M006-02, CA-M006-06 (parte), CA-M006-11 · **Plano:** §1, §5
- Inclui `PrinterRepository.findDefault`, a pendência montada em `app/`, a injeção e `appAreas`.
- **Pronto quando:** cada item da tabela de pendências aparece e leva ao campo certo; o bloco some sem pendência; a falha de uma verificação afeta só o item dela; e salvar um atalho volta ao resumo já atualizado.
- **Commit:** `feat(settings): mostra resumo e pendências [T008]`
- **Registro (28/12/2026):** `presentation/overview/`, `app/default_printer_pending.dart`, `settingsArea`, injeção regerada (`tool/gen.sh`), `PrinterRepository.findDefault`, regras de fronteira em `test/architecture/rules.dart` e `settings_overview_test.dart` (inclui 360 px com 200%). Em `appAreas`, Configurações vem depois de Materiais, como no design. Corrigida uma corrida no `createSimulation` dos testes de contrato. `flutter analyze` sem avisos; `flutter test --exclude-tags contract`: 694 verdes; `flutter test --tags contract`: 44 verdes.

## T009 — Manutenção geral na impressora
**Situação:** Concluída · **Depende de:** T006 · **Cobre:** RF-M006-08, RN-M006-01, CA-M006-08 · **Plano:** §5
- **Pronto quando:** os testes cobrem valor próprio, geral, geral não configurada, falha na leitura e atualização quando o valor geral muda; os testes da 004 continuam verdes.
- **Commit:** `feat(printers): mostra manutenção geral no detalhe [T009]`
- **Registro (28/12/2026):** `PrintersDeps` e `PrinterDetailCubit` leem `SettingsRepository`; `printer_maintenance_test.dart`. Em `printer_detail_test.dart` (004), a expectativa "Usa o valor geral de manutenção." virou "Geral, não configurada", como pede a RF-M006-08. `flutter analyze` sem avisos; `flutter test --exclude-tags contract`: 698 verdes.

## T010 — Validação
**Situação:** Concluída · **Depende de:** T001 a T009 · **Cobre:** todos os critérios
- `tool/check.sh`, `flutter test --tags contract` no Supabase **local** e `graphify update .`.
- Em aparelho, com o web aberto no mesmo banco local: CA-M006-03 e CA-M006-04 nos dois sistemas, leitor de tela e 360 px com fonte em 200%.
- **Pronto quando:** cada critério tem evidência com data e aparelho ou está como **não verificado**, e o índice está em `in_validation`.
- **Commit:** `docs(sdd): registra validação da 006 [T010]`
- **Registro (28/12/2026):** `settings_accessibility_test.dart` (diretrizes de toque, rótulo e contraste). `tool/check.sh`: formato e análise sem avisos, 699 testes verdes. `flutter test --tags contract` no Supabase local: 44 verdes. `graphify update .`. Um teste temporário confirmou que a injeção real resolve os repositórios; foi apagado.
- **Aparelho (na T010):** nada foi executado em aparelho ou simulador. O simulador iOS disponível não iniciou (`Invalid argument`) e não há AVD Android.

| Critério | Evidência automatizada (28/12/2026) | Verificação manual |
| --- | --- | --- |
| CA-M006-01 | `category_forms_test`, `settings_rules_test` | — |
| CA-M006-02 | `channel_rules_test`, `channel_form_test`, contrato dos canais | — |
| CA-M006-03 | contrato dos parâmetros (versão antiga em outra categoria) | Confirmada pelo usuário em 28/12/2026; aparelho não registrado |
| CA-M006-04 | contrato dos canais, `channel_form_test` | Confirmada pelo usuário em 28/12/2026; aparelho não registrado |
| CA-M006-05 | `category_forms_test`, contrato dos parâmetros | — |
| CA-M006-06 (parte) | `settings_overview_test` | A volta à simulação é da M008 |
| CA-M006-07 | `category_forms_test`, `settings_rules_test` | — |
| CA-M006-08 | `printer_maintenance_test`, `settings_rules_test` | — |
| CA-M006-09 | contrato dos canais, `channel_detail_test`, `settings_overview_test` | — |
| CA-M006-10 | `channel_form_test`, contrato dos canais | — |
| CA-M006-11 | `settings_overview_test` | — |
| CA-M006-12 | `settings_overview_test` (360 px, 200%), `settings_accessibility_test` | Confirmada pelo usuário em 28/12/2026; aparelho não registrado |

- **Arquivamento (28/12/2026):** no commit `bd9bee8`, `tool/check.sh` com formato e análise sem avisos e 699 testes verdes; `flutter test --tags contract` no Supabase local com 44 verdes. O usuário confirmou que CA-M006-03, CA-M006-04 (com o web) e CA-M006-12 (360 px, 200% e leitor de tela) passaram, sem informar os aparelhos.

**Ajustes em relação ao plano e ao design**

- No iOS, comissão e imposto ficam lado a lado e a margem abaixo: o botão "Avançar" não cabe em três colunas. No Android, três colunas, como no design.
- O detalhe do canal não configurado ganhou o aviso com "Configurar canal", como o detalhe da impressora faz com o cadastro incompleto.
- Na manutenção, o quadro "Vale para as simulações" aparece no modo orçamento, como no design.
- Em "Mais", Configurações vem depois de Materiais.


## Cobertura

| Requisito | Tarefas |
| --- | --- |
| RF-M006-01, 02, 09, 10 | T008 |
| RF-M006-03, 04 | T006, T007 |
| RF-M006-05 | T003 |
| RF-M006-06 | T004 |
| RF-M006-07 | T005 |
| RF-M006-08 | T009 |
| CA-M006-06, na volta à simulação | M008 |
| CA-M006-12 | T003 a T010 |
