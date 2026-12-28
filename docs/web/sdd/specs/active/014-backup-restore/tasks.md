# Tarefas — 014

Requisitos em [`spec.md`](spec.md) e projeto em [`plan.md`](plan.md).

**Pré-requisito:** 013 integrada à `main` (plan §9). Um commit por tarefa, na branch `feat/014-backup-restore`. Status possíveis: Pendente, Em andamento, Bloqueada e Concluída. Registre em cada tarefa os arquivos alterados, os comandos executados e os resultados.

Toda tarefa termina com `lint`, `typecheck`, `format:check` e `test` sem falhas. T001 a T003 também exigem `db:reset`, `db:lint`, `test:db` e `db:types`.

A página só entra no menu na T006; o lembrete, na T007.

## T001 — Cria a área de transferência e a exportação

- **Status:** Concluída
- **Objetivo:** Copiar tudo de um só momento e provar cedo que a solução cabe nos limites.
- **Referências:** RF-014-02, RF-014-04, RN-014-01, RN-014-05, RN-014-12, RN-014-14, RN-014-19, CA-014-07 a CA-014-10, CA-014-14, RNF-014-03; plan §3.1 a §3.4, P31, P32
- **Dependências:** nenhuma
- **Arquivos:** `supabase/migrations/<timestamp>_create_backup_export.sql`, `supabase/tests/18_backup.test.sql`, `src/infrastructure/supabase/database.types.ts`, `docs/sdd/project/architecture.md`, `docs/sdd/index.md`
- **Conclusão:**
  - Antes do commit, um protótipo descartável verifica a P31 e mede a P32 com `supabase-js` no banco local: exportar, enviar, ensaiar e aplicar 50 MB. **Se a P32 falhar, parar e levar ao usuário.**
  - Os tempos medidos ficam registrados na P32.
  - Status da 014 alterado para `in_progress` no índice.
- **Testes:** pgTAP: todas as tabelas e colunas não geradas; decimais como texto, inclusive `10.202105`; mais de 1.000 vendas; só autores citados, sem e-mail; partes de 500; registro só no `finish`; limpeza própria e após 24 horas, sem apagar importação em curso; `anon`, conta desativada e transferência alheia. Proteção permanente de tabelas e colunas. `02_security_guard` passando.
- **Commit:** `feat(database): cria a exportação de backup [T001]`
- **Evidência (25/12/2026):**
  - Arquivos: `20261225144007_create_backup_export.sql`, `18_backup.test.sql`, `database.types.ts`.
  - Red: `test:db` falhou em `private.backup_tables() does not exist`. Green: `db:reset` e `test:db` com 848 testes, todos passando; `db:lint`, `db:types`, `lint`, `typecheck`, `format:check` e `test` sem falhas.
  - Protótipo descartável (fora do repositório) verificou a P31 e mediu a P32; números na P32.

## T002 — Restaura o backup no banco

- **Status:** Concluída
- **Objetivo:** Substituir tudo em uma transação, preservando datas, autoria e números.
- **Referências:** RN-014-02, RN-014-04, RN-014-05, RN-014-07 a RN-014-12, RN-014-15, CA-014-01, CA-014-04, CA-014-11, CA-014-12, CA-014-14, CA-014-15; plan §3.3 e §3.5, P12, P31
- **Dependências:** T001
- **Arquivos:** `supabase/migrations/<timestamp>_create_backup_import.sql`, `supabase/tests/18_backup.test.sql`, `src/infrastructure/supabase/database.types.ts`, `docs/sdd/project/architecture.md`
- **Conclusão:** P12 e P31 resolvidas. Ensaio e aplicação usam a mesma função.
- **Testes:** pgTAP: ida e volta idêntica, exceto `version`; `default_cost_updated_at` e histórico de custos preservados; falha no meio e ensaio sem efeito; gatilhos ligados depois de sucesso, falha e ensaio; autor existente, ausente e com login sem perfil; próxima venda 41 no caso do CA-014-12; foto existente e ausente; versão acima da atual; impressão digital com inclusão, alteração e exclusão; limite de 2 MB por parte e 50 MB no total; tabela fora da lista; `anon`, conta desativada e transferência alheia.
- **Commit:** `feat(database): restaura o backup em uma transação [T002]`
- **Evidência (25/12/2026):**
  - Arquivos: `20261225144700_create_backup_import.sql`, `18_backup.test.sql`, `database.types.ts`.
  - Red: `test:db` falhou em `check_backup_import(uuid, jsonb) does not exist`. Green: `db:reset` e `test:db` com 900 testes, todos passando; `db:lint`, `db:types`, `lint`, `typecheck`, `format:check` e `test` sem falhas.
  - Desvio: o total no banco é 60 MB de `jsonb` (D91), e não 50 MB.
  - Até a T003, um conteúdo recusado no ensaio responde com o erro do banco, sem lista de problemas.

## T003 — Aponta os problemas do conteúdo

- **Status:** Concluída
- **Objetivo:** O ensaio dizer qual registro impede a importação.
- **Referências:** RF-014-05, RF-014-11, RN-014-03, RN-014-16, CA-014-03; plan §3.5
- **Dependências:** T002
- **Arquivos:** `supabase/migrations/<timestamp>_report_backup_problems.sql`, `supabase/tests/18_backup.test.sql`, `src/infrastructure/supabase/database.types.ts`
- **Conclusão:** Nenhum texto do arquivo nem detalhe interno do banco sai na resposta, só tabela, `id` e restrição.
- **Testes:** pgTAP: limite, obrigatório, unicidade, vínculo inexistente, campo a mais e a menos, soma de venda divergente, simulação sem material, produto incoerente, zero e duas linhas de parâmetros, contagem divergente; mais de 50 problemas; nada alterado em todos os casos.
- **Commit:** `feat(database): aponta os problemas do backup [T003]`
- **Evidência (25/12/2026):**
  - Arquivos: `20261225145000_report_backup_problems.sql`, `18_backup.test.sql`. `database.types.ts` sem mudança.
  - Red: `test:db` parou em `sales_channels_name_check`, sem lista de problemas. Green: `db:reset` e `test:db` com 921 testes, todos passando; `db:lint`, `db:types`, `lint`, `typecheck`, `format:check` e `test` sem falhas.
  - Resposta do ensaio: `problems` (até 50, com `table`, `id`, `constraint` e `column`) e `hidden`.

## T004 — Define formato, conversão e validação

- **Status:** Concluída
- **Objetivo:** Recusar no navegador o que já se sabe estar errado.
- **Referências:** RF-014-02, RF-014-04, RF-014-11, RN-014-03, RN-014-05, RN-014-06, RN-014-13, RN-014-16, CA-014-03, CA-014-06, CA-014-08, CA-014-16; plan §4
- **Dependências:** nenhuma
- **Arquivos:** `src/features/backup/domain/*` e testes
- **Conclusão:** O `domain/` não importa React, Supabase nem código de tela.
- **Testes:** Unitários da §8 do plano: texto canônico, recusas, conversão simulada, versão futura, repetidos, cada vínculo, unicidade, contagens, corte em 50, divisão em partes e lembrete com 6 dias e 23 horas, 7 dias e nunca.
- **Commit:** `feat(backup): define o formato e a validação do arquivo [T004]`
- **Evidência (25/12/2026):**
  - Arquivos: `src/features/backup/domain/{entities,tables,envelope,convert,parts,reminder,validate,BackupRepository}.ts` e testes; `src/testing/backup/sample.ts`.
  - Red: 5 arquivos de teste sem os módulos. Green: 72 testes; `lint`, `typecheck`, `format:check` e `test` sem falhas.
  - Desvio do plano §4: `BackupRepository.check` recebe o `File`, e não o `BackupFile`, porque integridade e esquema ficam em `data/`.

## T005 — Acessa o backup no Supabase

- **Status:** Concluída
- **Objetivo:** Repositório tipado, com andamento, interrupção e erros claros.
- **Referências:** RF-014-02, RF-014-05, RF-014-06, RN-014-05, RN-014-11, RN-014-14; plan §5 e §6
- **Dependências:** T003, T004
- **Arquivos:** `src/features/backup/data/*`, `src/features/backup/presentation/{backupKeys,useBackup}.ts`, `src/core/errors/{AppError,errorMapper}.ts`, `src/testing/backup/*` e testes
- **Conclusão:**
  - Nenhum DTO sai de `data/`.
  - Uma coluna nova em tabela do backup quebra o `typecheck` do esquema.
- **Testes:** Esquema com campo ausente, desconhecido e de tipo errado; decimal além do `number`; integridade calculada e conferida; com MSW: partes em ordem, contagem divergente, falha no meio, interrupção com descarte, falha só do `finish` e cada linha da tabela de erros do plano.
- **Commit:** `feat(backup): acessa a exportação e a importação [T005]`
- **Evidência (25/12/2026):**
  - Arquivos: `src/features/backup/data/{backupSchema,backupMapper,backupDatasource,backupRepository}.ts` e testes, `presentation/{backupKeys,useBackup}.ts`, `src/core/errors/{AppError,errorMapper}.ts`, `src/testing/backup/msw.ts`.
  - Red: os dois arquivos de teste sem os módulos. Green: 115 testes em `features/backup`; `lint`, `typecheck`, `format:check` e `test` sem falhas.
  - O repositório ganhou `recheck`, para repetir o ensaio sem reenviar as partes quando os dados mudam.

## T006 — Exporta o backup pela tela

- **Status:** Concluída
- **Objetivo:** Gerar o arquivo e saber quando foi o último.
- **Referências:** RF-014-01 a RF-014-04, RN-014-14, RNF-014-01, RNF-014-02, spec §5; plan §7
- **Dependências:** T005
- **Arquivos:** `src/features/backup/presentation/{BackupPage,ExportSection,LastExport}.tsx`, `src/features/backup/presentation/useExportBackup.ts`, `src/features/channels/presentation/SettingsNav.tsx`, `src/app/{router.tsx,routes.test.tsx}` e testes
- **Conclusão:** A aba Backup aparece em Configurações, com o aviso visível antes do botão.
- **Testes:** Com MSW: nome do arquivo no fuso de São Paulo; andamento; sucesso; falha sem download; data não registrada; última exportação carregando, ausente, com erro e nova tentativa; endereço sem HTTPS.
- **Commit:** `feat(backup): exporta o backup pela tela [T006]`
- **Evidência (25/12/2026):**
  - Arquivos: `presentation/{BackupPage,ExportSection,ExportControl,LastExport}.tsx`, `useExportBackup.ts`, `BackupPage.test.tsx`, `SettingsNav.tsx`, `router.tsx`, `routes.test.tsx`, `shared/lib/format.ts`, `testing/backup/render.tsx`.
  - Red: o teste da página sem o módulo. Green: `lint`, `typecheck`, `format:check` e `test` sem falhas.
  - `ExportControl` é o botão com andamento e falha, reaproveitado na T008.

## T007 — Lembra do backup no Dashboard

- **Status:** Concluída
- **Objetivo:** Reduzir o risco de esquecer.
- **Referências:** RF-014-04, RN-014-13, CA-014-16; plan §7
- **Dependências:** T006
- **Arquivos:** `src/features/backup/presentation/BackupReminder.tsx`, `src/features/dashboard/presentation/DashboardPage.tsx` e testes
- **Conclusão:** `backup` não importa `dashboard`.
- **Testes:** Com MSW: 6 e 7 dias; nunca exportado com e sem dados; carregando e erro sem aviso; link para a página; testes do Dashboard sem outra mudança.
- **Commit:** `feat(dashboard): lembra do backup após 7 dias [T007]`
- **Evidência (25/12/2026):**
  - Arquivos: `BackupReminder.tsx` e teste, `DashboardPage.tsx` e teste, `testing/dashboard/app.ts`.
  - Red: componente sem módulo e o teste novo do Dashboard. Green: `lint`, `typecheck`, `format:check` e `test` sem falhas.
  - Os testes antigos do Dashboard não mudaram; o simulador passou a responder a última exportação, por padrão recente.

## T008 — Importa o backup pela tela

- **Status:** Concluída
- **Objetivo:** Voltar a um backup sabendo o que será substituído.
- **Referências:** RF-014-05 a RF-014-11, RN-014-09, RN-014-11, RN-014-16, CA-014-03, CA-014-05, CA-014-11, RNF-014-01, spec §5; plan §6 e §7
- **Dependências:** T006
- **Arquivos:** `src/features/backup/presentation/{ImportSection,BackupComparison,BackupProblems,ConfirmImport}.tsx`, `src/features/backup/presentation/{useImportBackup.ts,BackupPage.tsx}` e testes
- **Conclusão:** Toda situação e mensagem da spec §5 existe na tela.
- **Testes:** Com MSW: cada recusa; problemas com tipo e registro, no singular, no plural e com excedente; quantidades lado a lado; fotos ausentes; exportar os dados atuais sem perder a validação; palavra ausente, errada e certa; dados alterados pedindo nova confirmação; sucesso com contagens e cache removido, mantendo a sessão; falha; resultado desconhecido; aviso ao sair; foco e anúncios.
- **Commit:** `feat(backup): importa o backup pela tela [T008]`
- **Evidência (25/12/2026):**
  - Arquivos: `presentation/{ImportSection,BackupComparison,BackupProblems,ConfirmImport}.tsx`, `{useImportBackup,labels}.ts`, `BackupPage.tsx`, `ImportSection.test.tsx`.
  - Red: os 28 testes da importação falhando. Green: `lint`, `typecheck`, `format:check` e `test` sem falhas.

## T009 — Valida no navegador, na imagem e documenta

- **Status:** Concluída
- **Objetivo:** Provar a volta completa no banco real e orientar o uso.
- **Referências:** RF-014-12, CA-014-01 a CA-014-16, RNF-014-01 a RNF-014-04; plan §8 a §11, P32 a P34
- **Dependências:** T007, T008
- **Arquivos:** `tests/e2e/{backup.spec.ts,fakeSupabase.ts}`, `tests/docker/backup.test.ts`, `README.md`, `docs/sdd/constitution.md`, `docs/sdd/project/architecture.md`, `docs/sdd/index.md`
- **Conclusão:**
  - `build`, `test:e2e` e `test:docker` sem falhas e sem teste ignorado.
  - P32 e P34 resolvidas. P33 fica aberta até o usuário testar em um projeto hospedado **sem dados reais**; o roteiro é registrado aqui.
  - O README compara o JSON com a cópia do banco: o que cada um preserva, fotos à parte, contas não incluídas e a necessidade de `db migrate`.
  - A constituição ganha a regra: mudar tabela do backup exige nova versão do arquivo e conversão.
  - Status da 014 alterado para `in_validation` no índice.
- **Testes:** E2E: exportar, alterar, importar e conferir; teclado; 360 px. Com Supabase local: ida e volta e projeto vazio; mais de 1.000 vendas; venda gravada durante a exportação; alteração entre validação e confirmação; formulário aberto antes da importação; 50 MB; leitura durante a importação; conta desativada; comandos `user` com perfis importados; CSP sem violação.
- **Commit:** `test(backup): valida o backup na imagem e documenta [T009]`
- **Evidência (25/12/2026):**
  - Arquivos: `tests/e2e/backup.spec.ts`, `tests/docker/{backup.test.ts,fixtures/backup/seed.sql}`, `src/testing/backup/sample.ts`, `README.md`, `constitution.md`, `architecture.md`, `index.md`. O `fakeSupabase.ts` não mudou: o backup simulado fica no próprio `backup.spec.ts`.
  - `lint`, `typecheck`, `format:check`, `test` e `build` sem falhas; `test:e2e` com 88 testes; `test:docker` com 110, nenhum ignorado; `test:db` com 921.
  - Imagem, 49,4 MB e mais de 29 mil vendas: `begin_backup_export` 1,3 s, ensaio 2,4 s, aplicação 2,5 s; leitura respondendo durante a aplicação; sem violação da CSP.
  - Uma falha intermitente no E2E de teclado era do teste (escuta do seletor de arquivo ligada junto com a tecla); corrigida, passou 50 de 50 repetições.

### Roteiro da P33 (pelo usuário)

Em um projeto Supabase hospedado de teste, no plano gratuito e **sem dados reais**:

1. Configure o `.env` para o projeto de teste; rode `docker compose build`, `docker compose run --rm cli db migrate`, crie um login e suba o web.
2. Cadastre alguns registros de cada área (ou gere volume, para chegar perto de 50 MB).
3. Em **Configurações → Backup**, exporte. Altere e exclua registros. Importe o arquivo e confirme.
4. Confira totais, datas, autores e o número da próxima venda.
5. Durante a importação, navegue em outra aba: as consultas devem responder, sem erro de schema.
6. Anote o tempo das chamadas `check_backup_import` e `apply_backup_import` (aba Rede do navegador); cada uma deve ficar abaixo de 55 s.

### Correção do versionamento (T004 a T008)

A regra `backup/` do `.gitignore`, feita para os dumps da raiz, casava com qualquer pasta `backup`. Os commits da T004 à T008 saíram **sem** `src/features/backup/`, `src/testing/backup/` e a semente da imagem, e não compilam isolados. A regra virou `/backup/`, e os arquivos entraram, já formatados, em um commit próprio de correção. As verificações anteriores rodaram sobre os arquivos em disco; o `format:check` não os lia, porque o Prettier respeita o `.gitignore`.

### Limitações conhecidas

- **RN-014-19:** uma validação abandonada sem descarte (aba fechada, por exemplo) é apagada na próxima **importação** da pessoa ou após 24 horas, e não na próxima exportação: o plano §7 preserva a importação em curso durante "Exportar dados atuais".
- O arquivo exportado não é limitado a 50 MB; acima disso, a importação o recusa, e resta a cópia do banco.

## Cobertura

| Requisitos | Tarefas |
| --- | --- |
| RF-014-01, RF-014-03 | T006, T009 |
| RF-014-02 | T001, T004 a T006 |
| RF-014-04 | T001, T004, T006, T007 |
| RF-014-05 | T003, T005, T008 |
| RF-014-06 | T005, T008 |
| RF-014-07 a RF-014-10 | T008, T009 |
| RF-014-11 | T003, T004, T008 |
| RF-014-12 | T009 |
| RN-014-01, RN-014-14, RN-014-19 | T001, T005, T006, T009 |
| RN-014-02, RN-014-04, RN-014-07, RN-014-08, RN-014-10, RN-014-15 | T002, T009 |
| RN-014-03, RN-014-16 | T003, T004, T008 |
| RN-014-05 | T001, T002, T004, T005 |
| RN-014-06 | T004 |
| RN-014-09, RN-014-17 | T002, T008 |
| RN-014-11 | T002, T005, T008, T009 |
| RN-014-12, RN-014-18 | T001 a T003 |
| RN-014-13 | T004, T007 |
| RNF-014-01, RNF-014-02 | T006, T008, T009 |
| RNF-014-03, RNF-014-04 | T001, T009 |
| CA-014-01, CA-014-02, CA-014-04, CA-014-11 a CA-014-13, CA-014-15 | T002, T008, T009 |
| CA-014-03, CA-014-05, CA-014-06, CA-014-16 | T003, T004, T007 a T009 |
| CA-014-07 a CA-014-10 | T001, T004, T009 |
| CA-014-14 | T001, T002, T009 |
