# Tarefas — 003

**Status final:** `completed` · **Concluída e arquivada em:** 23/12/2026, depois da reexecução das validações pelo `spec-react-archive`. Os caminhos em `specs/active/` citados nas tarefas são históricos.

**Validação do arquivamento (23/12/2026):** `format:check`, `lint`, `typecheck` e `build` sem falhas, sem o cadastro de exemplo no `dist`; `test` 517/517; `test:e2e` 22/22; `test:docker` 35/35. Depois de `supabase db reset` no local: `db:lint` sem erros, `test:db` 68/68 e tipos gerados iguais aos versionados.

**Ressalvas:** a migration `20261223224333_create_record_tracking.sql` não foi conferida no projeto hospedado. A RN-003-03 está registrada como regra, e a prova fica para a primeira `rpc`. A spec 004 deve repetir CA-003-02 a CA-003-06 com impressoras reais. Outros navegadores, leitor de tela real e aparelho real não foram testados.

Um commit por tarefa, na branch `feat/003-app-shell-ui`. Status possíveis: Pendente, Em andamento, Bloqueada e Concluída. Registre em cada tarefa os arquivos alterados, os comandos executados e os resultados.

Toda tarefa termina com `lint`, `typecheck`, `format:check` e `test` sem falhas.

## T001 — Controla autoria e versão no banco

- **Status:** Concluída
- **Objetivo:** Autoria e detecção de conflito garantidas pelo banco.
- **Referências:** RN-003-01, RN-003-02, RN-003-06; plan §2 e §11
- **Dependências:** nenhuma
- **Arquivos:** `supabase/migrations/<timestamp>_create_record_tracking.sql`, `supabase/tests/05_record_tracking.test.sql`, `docs/sdd/project/architecture.md`
- **Conclusão:**
  - `db:reset` aplica tudo do zero, e `db:lint` não aponta erro.
  - Os tipos gerados não mudam, pois a função fica em `private`.
  - D31 a D36 e P9 a P12 registradas.
- **Testes:** pgTAP com tabela de teste: autoria, datas, versão e `id` forjados são ignorados; alteração com versão antiga grava zero linhas (CA-003-04); inserção sem usuário fica sem autor; conta desativada e `anon` negados; `02_security_guard` continua passando.
- **Commit:** `feat(database): controla autoria e versão dos registros [T001]`
- **Evidência:**
  - Arquivos: `supabase/migrations/20261223224333_create_record_tracking.sql`, `supabase/tests/05_record_tracking.test.sql`, `docs/sdd/project/architecture.md`.
  - Red: `supabase test db` falhou com `function private.track_record() does not exist`.
  - Green: `db:reset` e `db:lint` sem erro; `test:db` com 5 arquivos e 68 testes, inclusive `02_security_guard`; `db:types` sem alteração.
  - `lint`, `typecheck`, `format:check` e `test` (311) sem falhas.

## T002 — Cria leitura e formatos de valores

- **Status:** Concluída
- **Objetivo:** Uma única regra para ler e exibir números, tempos e datas.
- **Referências:** RF-003-09, spec §4 (Formatos) e §6; plan §3 e §8
- **Dependências:** nenhuma
- **Arquivos:** `src/core/decimal.ts`, `src/shared/lib/format.ts` e testes
- **Conclusão:**
  - Todas as linhas das tabelas de formato e de leitura da spec viram teste.
  - Nenhum decimal passa por `number`.
- **Testes:** Unitários com valor além da precisão de `number`, negativo, zero, vazio, `10.202105`, e data próxima da meia-noite em UTC.
- **Commit:** `feat(core): lê e formata valores em pt-BR [T002]`
- **Evidência:**
  - Arquivos: `src/core/decimal.ts`, `src/shared/lib/format.ts`, os dois testes e `tsconfig.app.json` (lib `ES2023.Intl`, para o `Intl` aceitar decimal em texto).
  - Red: os dois arquivos de teste falharam porque os módulos não existiam.
  - Green: 80 testes novos; `lint`, `typecheck`, `format:check` e `test` (391) sem falhas.
  - Além das linhas da spec: `0.500` é recusado pelo separador, para não virar quinhentos; `5,` e `,5` são aceitos.

## T003 — Trata conflito, registro ausente e falta de rede

- **Status:** Concluída
- **Objetivo:** Nenhuma gravação falha ou é sobrescrita em silêncio.
- **Referências:** RN-003-02, RN-003-04; plan §3 e §4
- **Dependências:** T001
- **Arquivos:** `src/core/errors/`, `src/core/records.ts`, `src/app/createQueryClient.ts` e testes
- **Conclusão:**
  - `CONFLICT` e `NOT_FOUND` têm mensagem própria; `CF001` e `CF002` são mapeados.
  - Sem rede, a mutation falha em vez de ficar pausada.
  - `NOT_FOUND` confere o perfil, como `FORBIDDEN`.
- **Testes:** Unitários de erros e `resolveMissedWrite`; mutation com o navegador offline; os testes de sessão da 002 continuam passando.
- **Commit:** `feat(core): trata conflito de edição e falta de rede [T003]`
- **Evidência:**
  - Arquivos: `src/core/errors/{AppError,errorMapper}.ts`, `src/core/records.ts`, `src/app/createQueryClient.ts`, `src/features/auth/presentation/SessionProvider.tsx` e testes.
  - Red: 6 testes novos falharam antes da implementação.
  - Green: `lint`, `typecheck`, `format:check` e `test` (402) sem falhas, com os testes de sessão da 002.
  - O `fetchQuery` do perfil no `SessionProvider` ganhou `retry: false`, para não herdar a nova repetição global.

## T004 — Ajusta o tema e as peças básicas

- **Status:** Concluída
- **Objetivo:** Base visual acessível.
- **Referências:** RF-003-05, RF-003-07, RF-003-08, RNF-003-01, RN-003-05; plan §8
- **Dependências:** T002
- **Arquivos:** `src/styles/index.css`, `src/shared/ui/{signed-amount,record-info,empty-state,sheet}.tsx`, `src/shared/lib/useMediaQuery.ts`, `eslint.config.js`, `tests/setup.ts`, `tests/e2e/focusContrast.spec.ts`
- **Conclusão:**
  - Bordas de campo têm contraste 3:1, e textos, 4,5:1.
  - Autor nulo aparece como "Sistema".
  - `dangerouslySetInnerHTML` é recusado pelo ESLint.
- **Testes:** Integração de `SignedAmount` e `RecordInfo`, com HTML digitado exibido como texto; contraste no Playwright; regra de lint.
- **Commit:** `feat(ui): define tema claro e peças básicas da interface [T004]`
- **Evidência:**
  - Arquivos: `src/styles/index.css`, `src/shared/ui/{signed-amount,record-info,empty-state,sheet,not-informed}.tsx`, `src/shared/lib/useMediaQuery.ts`, `eslint.config.js`, `tests/setup.ts`, `tests/lint/dangerousHtml.test.ts`, `tests/e2e/focusContrast.spec.ts` e testes.
  - Red: os testes novos falharam antes da implementação.
  - Green: `lint`, `typecheck`, `format:check` e `test` sem falhas; `playwright test focusContrast` com 3 aprovados, inclusive o contraste dos tokens do tema.
  - `not-informed.tsx` não estava no plano: é o `—` lido como "não informado" (spec §4).

## T005 — Cria o shell, o menu e o cabeçalho

- **Status:** Concluída
- **Objetivo:** Navegação em qualquer largura, sem alterar a sessão.
- **Referências:** RF-003-01, RF-003-02, RF-003-08, RNF-003-02; plan §5
- **Dependências:** T004
- **Arquivos:** `src/app/{AppShell,ProtectedLayout}.tsx`, `src/app/navigation.ts`, `src/shared/ui/page-header.tsx`, `src/features/auth/presentation/ChangePasswordPage.tsx`, `src/app/*.test.tsx`
- **Conclusão:**
  - Sessão expirada, troca de conta, saída com alterações e acesso removido funcionam como na 002.
  - A gaveta fecha ao navegar e devolve o foco ao botão.
  - Há um único `h1` por página, e o título da aba acompanha.
- **Testes:** Integração de destaque, gaveta, atalho para o conteúdo, foco e cabeçalho com ação; `auth.test.tsx` e `account.test.tsx` passando.
- **Commit:** `feat(shell): adiciona menu lateral e cabeçalho [T005]`
- **Evidência:**
  - Arquivos: `src/app/{AppShell,ProtectedLayout,router}.tsx`, `src/app/navigation.ts`, `src/shared/ui/page-header.tsx`, `src/features/auth/presentation/{ChangePasswordPage,UserMenu}.tsx`, `src/app/{AppShell,App}.test.tsx`, `src/shared/ui/page-header.test.tsx`.
  - Red: 14 testes novos falharam antes da implementação.
  - Green: `lint`, `typecheck`, `format:check` e `test` (429) sem falhas, com `auth.test.tsx` e `account.test.tsx` sem alteração.
  - Desvio: a gaveta devolve o foco ao botão quando fecha sem trocar de página (Esc, fechar, área atual). Quando a página muda, o foco vai ao conteúdo, porque a RNF-003-02 (spec) prevalece sobre o texto do plano §5.
  - `App.test.tsx`: o nome do sistema deixou de ser `h1`, e o foco até "Tentar novamente" parte do menu do usuário.
  - O Dashboard provisório ficou no `router.tsx` até a T006.

## T006 — Cria as áreas e a página não encontrada

- **Status:** Concluída
- **Objetivo:** As oito áreas abrem pelo menu e pelo endereço.
- **Referências:** RF-003-03, RF-003-04, RF-003-18, RNF-003-03, CA-003-01; plan §5 e §9
- **Dependências:** T005
- **Arquivos:** `src/app/router.tsx`, `src/app/{DashboardPage,UnderConstructionPage,NotFoundPage}.tsx`, `src/app/App.test.tsx`, `tests/e2e/{connection,auth,navigation}.spec.ts`, `tests/docker/container.test.ts`
- **Conclusão:**
  - O status de conexão fica em `/`; `/products` e `/sales` mostram a própria área.
  - Erro em uma página mantém menu e cabeçalho.
  - `NotFoundPage` serve a endereço e a registro inexistentes.
  - Cada critério da 001 e da 002 alterado nos testes continua coberto.
- **Testes:** E2E das oito áreas em desktop e 360 px, sem rolagem lateral; endereço inexistente; `test:e2e` e `test:docker` completos.
- **Commit:** `feat(shell): cria as oito áreas e a página não encontrada [T006]`
- **Evidência:**
  - Arquivos: `src/app/{router,DashboardPage,UnderConstructionPage,NotFoundPage}.tsx`, `src/app/{routes,auth}.test.tsx`, `tests/e2e/{connection,auth,navigation}.spec.ts`, `tests/docker/container.test.ts`.
  - Red: 12 testes de rota falharam antes da implementação.
  - Green: `lint`, `typecheck`, `format:check` e `test` (441); `test:e2e` com 16; `test:docker` com 33; `build` sem erro, com uma parte por página.
  - `auth.test.tsx` também mudou (não previsto no plano §9): `/sales` agora confere o título "Vendas" em vez do status de conexão. Os critérios cobertos são os mesmos.

## T007 — Cria os campos com máscara

- **Status:** Concluída
- **Objetivo:** Digitar e colar valores sem erro de interpretação.
- **Referências:** RF-003-09, RF-003-13, CA-003-02; plan §7
- **Dependências:** T002, T004
- **Arquivos:** `src/shared/ui/{money-input,percent-input,duration-input,form-field}.tsx`, `src/shared/lib/fieldSchemas.ts` e testes
- **Conclusão:**
  - `1234,5` mostra `R$ 1.234,50` e entrega `1234.50`.
  - Entrar e sair do campo sem mudar nada não marca alteração.
  - Texto inválido permanece no campo com a mensagem da spec.
- **Testes:** Integração de digitar, colar, vazio, zero, negativo e tempo com 60 minutos; rótulos e erros ligados aos campos.
- **Commit:** `feat(ui): adiciona campos de dinheiro, percentual e tempo [T007]`
- **Evidência:**
  - Arquivos: `src/shared/ui/{money-input,percent-input,decimal-input,duration-input,form-field}.tsx`, `src/shared/lib/fieldSchemas.ts` e testes.
  - Red: os dois arquivos de teste falharam porque os módulos não existiam.
  - Green: `lint`, `typecheck`, `format:check` e `test` sem falhas.
  - `decimal-input.tsx` não estava no plano: é a base comum de dinheiro e percentual. Ao sair do campo, um valor válido é normalizado para o texto sem milhares.

## T008 — Cria a base de formulário e os avisos

- **Status:** Concluída
- **Objetivo:** Salvar com segurança e sem repetir código.
- **Referências:** RF-003-13 a RF-003-17, RN-003-02, RN-003-04, RNF-003-04; plan §7; P9
- **Dependências:** T003, T007
- **Arquivos:** `src/shared/lib/useRecordForm.ts`, `src/shared/ui/{toaster,conflict-dialog,confirm-dialog}.tsx`, `src/app/AppProviders.tsx`, `src/testing/sample/`, `tests/docker/container.test.ts`, `package.json`
- **Conclusão:**
  - Dois envios seguidos geram uma só requisição.
  - Refetch não altera formulário aberto nem esconde conflito.
  - Depois de salvar, a navegação não dispara o aviso de saída.
  - P9 verificada na imagem e registrada; a CSP não muda.
- **Testes:** Integração com o cadastro de exemplo: foco no primeiro erro, `DUPLICATE` no campo, falha de rede, conflito com as duas opções, registro excluído, saída sem salvar e exclusão confirmada; Docker sem violação da CSP ao abrir a gaveta e exibir um aviso.
- **Commit:** `feat(ui): cria base de formulário com conflito e avisos [T008]`
- **Evidência:**
  - Arquivos: `src/shared/lib/useRecordForm.ts`, `src/shared/ui/{toaster,conflict-dialog,confirm-dialog,form-failure,overlay,dialog,sheet,dropdown-menu}.tsx`, `src/app/AppProviders.tsx`, `src/styles/index.css`, `src/testing/sample/`, `tests/e2e/harness/`, `tests/docker/container.test.ts`, `tsconfig.{app,node}.json`.
  - Red: os testes do cadastro de exemplo falharam sem a implementação; na imagem, a gaveta não travava a rolagem e o console acusava violação de `style-src`.
  - Green: `lint`, `typecheck`, `format:check` e `test` (485); `test:docker` (35) sem violação da CSP; `test:e2e` (16); `build` sem o cadastro de exemplo no `dist`.
  - P9: o `sonner` foi instalado, reprovado na imagem e removido. `package.json` terminou sem dependência nova nesta tarefa.
  - Além do plano: `overlay.tsx`, `form-failure.tsx` e o menu do usuário não modal, que também violava a CSP desde a 002.
  - O teste da imagem compila o harness numa pasta temporária e o monta no lugar de `/app/web`, para exibir um aviso sob a mesma CSP sem colocar o cadastro de exemplo na imagem.

## T009 — Cria a base de listagem

- **Status:** Concluída
- **Objetivo:** Listas com filtros, ordenação e paginação no servidor.
- **Referências:** RF-003-06, RF-003-10 a RF-003-12, CA-003-03; plan §6; P10, P11
- **Dependências:** T003, T004
- **Arquivos:** `src/shared/lib/{listParams,useListParams}.ts`, `src/shared/ui/{data-table,pagination}.tsx`, `src/testing/sample/`, `package.json`
- **Conclusão:**
  - Os quatro estados aparecem nas situações da spec §7.
  - Parâmetro inválido no endereço é ignorado; filtro novo volta à página 1.
  - P10 e P11 verificadas contra o Supabase local e registradas.
- **Testes:** Unitários de leitura e escrita da URL e de escape da busca; integração de cada estado, ordenação, cartões no celular e página além do fim.
- **Commit:** `feat(ui): cria base de listagem com filtros na URL [T009]`
- **Evidência:**
  - Arquivos: `src/shared/lib/{listParams,useListParams}.ts`, `src/shared/ui/{data-table,pagination,search-input}.tsx`, `src/testing/sample/`, `tests/docker/container.test.ts`, `package.json`, `package-lock.json`, `docs/sdd/project/architecture.md`.
  - Dependência nova: `@tanstack/react-table` 9.3.7 (API `useTable`, diferente da v8).
  - Red: 15 testes novos falharam antes da implementação.
  - Green: `lint`, `typecheck`, `format:check` e `test` (516) sem falhas.
  - P10 e P11 verificadas no Supabase local com tabela temporária, removida em seguida.
  - `search-input.tsx` não estava no plano. No celular, a ordenação é um seletor "Ordenar por", porque os cartões não têm cabeçalho.

## T010 — Prova os critérios de ponta a ponta e documenta

- **Status:** Concluída
- **Objetivo:** Comprovar os seis critérios e orientar as próximas specs.
- **Referências:** CA-003-01 a CA-003-06, RN-003-03; plan §2 e §9
- **Dependências:** T006, T008, T009
- **Arquivos:** `tests/e2e/harness/`, `tests/e2e/patterns.spec.ts`, `docs/sdd/constitution.md`, `docs/sdd/project/architecture.md`, `docs/sdd/index.md`, `README.md`
- **Conclusão:**
  - Filtro após atualizar, cadastro só por teclado, duas sessões em conflito e gravação sem rede passam no Playwright.
  - O harness e o cadastro de exemplo não aparecem no `dist`.
  - A constituição §5 traz o padrão de autoria, versão e `rpc`; a §6, os de lista e formulário.
  - O README descreve o menu e a atualização com `db migrate`.
  - Status alterado para `in_validation`.
- **Testes:** `lint`, `typecheck`, `format:check`, `test`, `test:db`, `db:lint`, `test:e2e`, `test:docker` e `build`.
- **Commit:** `test(shell): valida os padrões de interface e documenta o uso [T010]`
- **Evidência:**
  - Arquivos: `tests/e2e/patterns.spec.ts`, `docs/sdd/constitution.md`, `docs/sdd/project/architecture.md`, `docs/sdd/index.md`, `README.md` e `spec.md` (status).
  - `tests/e2e/harness/` nasceu na T008, para o teste da imagem.
  - Os testes de `patterns.spec.ts` validam o que as tarefas anteriores implementaram; passaram já na primeira execução.
  - `lint`, `typecheck`, `format:check`, `test` (517), `test:db` (68) e `db:lint` sem erro; `test:e2e` (22); `test:docker` (35); `build` sem erro, sem o harness nem o cadastro de exemplo no `dist`.
  - Revisão visual por capturas: commit `46609e7` corrige a borda preta (padrão do Tailwind v4) e acrescenta "Fechar menu" na gaveta, com testes.
  - Não verificado: projeto Supabase hospedado, outros navegadores além do Chromium, leitor de tela real e aparelho real.

## Rastreabilidade

| Requisito | Tarefas | Requisito | Tarefas |
| --- | --- | --- | --- |
| RF-003-01 | T005, T006 | RF-003-10 | T009 |
| RF-003-02 | T005 | RF-003-11 | T009, T010 |
| RF-003-03 | T006 | RF-003-12 | T009 |
| RF-003-04 | T006 | RF-003-13 | T007, T008 |
| RF-003-05 | T004 | RF-003-14 | T008 |
| RF-003-06 | T006, T009 | RF-003-15 | T008 |
| RF-003-07 | T004 | RF-003-16 | T008 |
| RF-003-08 | T004, T005 | RF-003-17 | T008 |
| RF-003-09 | T002, T007 | RF-003-18 | T006 |
| RNF-003-01 | T004 | RNF-003-02 | T005 |
| RNF-003-03 | T006 | RNF-003-04 | T008 |
| RN-003-01 | T001, T004 | RN-003-02 | T001, T003, T008 |
| RN-003-03 | T010 (regra); prova na primeira `rpc` | RN-003-04 | T003, T008 |
| RN-003-05 | T004 | RN-003-06 | T001, T004 |

| Critério | Tarefas | Critério | Tarefas |
| --- | --- | --- | --- |
| CA-003-01 | T006 | CA-003-04 | T001, T008, T010 |
| CA-003-02 | T007, T010 | CA-003-05 | T003, T008, T010 |
| CA-003-03 | T009, T010 | CA-003-06 | T010 |
