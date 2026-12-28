# 004 — Tarefas

[Spec](spec.md) · [Plano](plan.md) · Branch `feat/004-printers` · Um commit por tarefa

Situações: *Pendente*, *Em andamento*, *Bloqueada*, *Concluída*. Ao concluir, registrar arquivos, comandos e resultados reais abaixo da tarefa.

## T001 — Domínio
**Situação:** Concluída · **Depende de:** 005 · **Cobre:** RN-004-01, RN-004-09, CA-M004-02 · **Plano:** §2
- **Pronto quando:** os casos de `printerRules.test.ts` do web passam, menos os de sugestão de potência, que ficam para a M008.

**Registro:** arquivos: `lib/features/printers/domain/`, `test/features/printers/printer_rules_test.dart`. `tool/check.sh` verde. Branch `feat/004-printers` a partir de `feat/005-materials`.

## T002 — Dados
**Situação:** Concluída · **Depende de:** T001 · **Cobre:** CA-M004-01, 03, 06, 07 · **Plano:** §3, §4
- **Pronto quando:** o contrato cobre criar e editar com potências, apagar um campo, filtros e ordens, conflito, inexistente, padrão única, arquivar a padrão, estimativas, tipo inexistente e em uso.

**Registro:** arquivos: `printers/data/`, `test/contract/printer_contract_test.dart`, `printer_dto_test.dart`; `RecordChanges.publishAll` (troca de padrão avisa sem `id`) e `RecordDetailCubit`. `flutter test --tags contract`: 31 verdes no Supabase local, com a padrão anterior restaurada no fim.

## T003 — Lista, filtros e "Mais"
**Situação:** Concluída · **Depende de:** T002 · **Cobre:** RF-M004-01, RF-M004-07 · **Plano:** §3, §5
- **Pronto quando:** os testes cobrem completa, incompleta com o que falta, padrão, arquivada, vazia, contagem no singular e no plural e contagem que falha.

**Registro:** arquivos: `printers/presentation/` (área, lista, filtros, contagem em "Mais"), injeção e `appAreas`, testes em `test/features/printers/`. `tool/check.sh`: 597 verdes.

## T004 — Formulário
**Situação:** Concluída · **Depende de:** T002 · **Cobre:** RF-M004-03, RF-M004-04, CA-M004-02, CA-M004-04 · **Plano:** §4, §5
- **Pronto quando:** a depreciação muda a cada tecla, e cada mensagem de campo da §6 da spec aparece no lugar certo.

**Registro:** arquivos: `printers/presentation/form/`, rotas de `/printers`, `RecordFormCubit.setError` (máxima conferida a cada potência depois do primeiro erro). `tool/check.sh` verde.

## T005 — Tipo excluído durante o cadastro
**Situação:** Concluída · **Depende de:** T004 · **Cobre:** CA-M004-08, RF-005-11 · **Plano:** §4
- **Pronto quando:** a mensagem cita o tipo, o digitado continua, e apagar a potência permite salvar.

**Registro:** arquivos: `printer_form_page.dart`, teste em `printer_form_test.dart`. O formulário relê os tipos, cita o excluído pelo nome da abertura, rola até o aviso e tira o campo quando a potência é apagada. `tool/check.sh` verde.

## T006 — Detalhe
**Situação:** Concluída · **Depende de:** T004 · **Cobre:** RF-M004-02, 05, 06, CA-M004-05 · **Plano:** §5
- **Pronto quando:** todos os campos da §3 da spec aparecem, "Completar cadastro" abre com o foco certo, e o aviso de estimativas segue o banco.

**Registro:** arquivos: `printers/presentation/detail/`, `printer_detail_test.dart`. Com um só dado faltando, o aviso diz "Sem esse dado" (a spec só traz o plural). `tool/check.sh` verde.

## T007 — Ações
**Situação:** Concluída · **Depende de:** T006 · **Cobre:** RF-M004-02, CA-M004-03, CA-M004-06 · **Plano:** §4
- **Pronto quando:** os testes cobrem definir padrão, arquivar e excluir com o aviso da padrão, reativar com nome repetido, recusa com e sem "Arquivar impressora" e "Definir como padrão" ausente quando não se aplica.

**Registro:** arquivos: `printer_detail_page.dart`, `printer_detail_cubit.dart`, `printer_actions_test.dart`. `tool/check.sh`: 622 verdes.

## T008 — Validação
**Situação:** Concluída · **Depende de:** T001 a T007 · **Cobre:** CA-M004-01, CA-M004-05, CA-M003-07
- Nos dois sistemas, com o web aberto no mesmo banco local: conferência cruzada, A1 Mini completada, leitor de tela e 360 px com fonte em 200%.
- **Pronto quando:** cada critério tem evidência com data e aparelho ou está como **não verificado**, e o índice está em `in_validation`.

**Registro (28/12/2026):** validação automatizada feita; as verificações em aparelho **não foram feitas** (nenhum aparelho ou emulador conectado). `tool/check.sh` (623 testes) e `flutter test --tags contract` (31, Supabase local) verdes. `tool/build.sh dev apk --debug` gera o APK; iOS não foi compilado.

| Critério | Evidência | Situação |
| --- | --- | --- |
| CA-M004-01 | `printer_contract_test.dart`, `printer_dto_test.dart` | gravação e leitura verificadas; conferência com o web aberto **não verificada** |
| CA-M004-02 | `printer_rules_test.dart`, `printer_form_test.dart` | verificado por teste |
| CA-M004-03 | `printer_actions_test.dart`, `printer_contract_test.dart` | verificado por teste |
| CA-M004-04 | `printer_form_test.dart` | verificado por teste |
| CA-M004-05 | `printer_detail_test.dart` (sobre impressora igual à A1 Mini, em memória) | verificado por teste; a A1 Mini do banco **não foi completada** |
| CA-M004-06 | `printer_actions_test.dart`, `printer_contract_test.dart` | verificado por teste |
| CA-M004-07 | `printer_contract_test.dart` | verificado no banco local |
| CA-M004-08 | `printer_form_test.dart`, `printer_contract_test.dart` | verificado por teste |
| CA-M003-07 | telas em 360 px com fonte em 200%, `printers_accessibility_test.dart` | diretrizes verificadas; VoiceOver e TalkBack **não verificados** |

## Encerramento

**Status:** `completed` · **Arquivada em:** 28/12/2026

Revalidação em 28/12/2026, no commit `832e28a`: `tool/check.sh` (formato, análise sem apontamentos, 623 testes) e `flutter test --tags contract` (31, Supabase local), todos verdes.

O usuário confirmou em 28/12/2026 que fez as verificações que o registro da T008 deixava abertas, e que passaram: conferência cruzada com o web (CA-M004-01), A1 Mini do banco completada (CA-M004-05) e, no aparelho, VoiceOver, TalkBack e 360 px com fonte em 200% (CA-M003-07). Os aparelhos e as versões não foram registrados.
