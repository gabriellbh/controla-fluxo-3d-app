# Tarefas — 001

**Status final:** `completed` · **Concluída e arquivada em:** 23/12/2026, depois da reexecução das validações pelo `spec-react-archive`. Os caminhos em `specs/active/` citados nas tarefas são históricos.

Um commit por tarefa, na branch `feat/001-foundation-docker-supabase`. Status possíveis: Pendente, Em andamento, Bloqueada e Concluída. Registre em cada tarefa os arquivos alterados, os comandos executados e os resultados.

## T001 — Cria o projeto base

- **Status:** Concluída
- **Objetivo:** Base React executável e verificável.
- **Referências:** RF-001-01, RF-001-02, RF-001-03; plan §1
- **Dependências:** nenhuma
- **Arquivos:** `package.json`, lockfile, `tsconfig*.json`, `vite.config.ts`, `eslint.config.js`, configuração do Prettier e do Husky, `index.html`, `.gitignore`, `src/app/`, `src/styles/`, `src/shared/ui/`
- **Conclusão:**
  - Scripts `dev`, `lint`, `typecheck`, `test`, `test:e2e` e `build` funcionam.
  - TypeScript em `strict` e alias `@/` ativos.
  - ESLint impede `domain/` de importar React, Supabase, `data/` ou `presentation/`.
  - `.env*` está ignorado, exceto `.env.example`.
- **Testes:** Teste de renderização inicial; import proibido em `domain/` reprova no lint.
- **Commit:** `chore(setup): cria base React com TypeScript e Tailwind [T001]`
- **Evidência:** `package.json`, `package-lock.json`, `tsconfig*.json`, `vite.config.ts`, `playwright.config.ts`, `eslint.config.js`, `.prettierrc`, `.prettierignore`, `.husky/`, `.gitignore`, `components.json`, `index.html`, `src/`, `tests/`. Red: 11 falhas antes do `App` e das regras de lint. Depois: `npm run test` → 14/14; `lint`, `typecheck`, `build`, `format:check` → 0; `test:e2e` → 1/1; `npm run dev` → HTTP 200. Desvios: `npm` (sem lockfile prévio); TypeScript 6.0 porque `typescript-eslint` não aceita o 7; Playwright e um smoke E2E já nesta tarefa para `test:e2e` funcionar; `components.json` criado, componentes do shadcn/ui entram na T004, que os usa.

## T002 — Valida e entrega a configuração em tempo de execução

- **Status:** Concluída
- **Objetivo:** Uma regra única para web, CLI e desenvolvimento.
- **Referências:** RF-001-07, RF-001-11, RF-001-12, RN-001-01, RN-001-05; plan §4
- **Dependências:** T001
- **Arquivos:** `config/runtimeConfig.ts`, `src/infrastructure/config/`, `vite.config.ts`, `index.html`, `.env.example`
- **Conclusão:**
  - Erros citam a variável e nunca o valor.
  - Chave `sb_secret_` é recusada no lugar da pública.
  - O Vite lê só `.env.development.local`.
  - `.env.example` comenta as cinco variáveis, sem valores reais.
- **Testes:** Unitários de valores válidos, ausentes, inválidos e com caracteres de escape (CA-001-07).
- **Commit:** `feat(config): valida configuração em tempo de execução [T002]`
- **Evidência:** `config/runtimeConfig.ts`, `config/devConfigPlugin.ts` e testes, `src/infrastructure/config/`, `vite.config.ts` (`envDir: false`), `index.html`, `.env.example`, `tsconfig*.json`; dependência `zod`. Red: módulos inexistentes. Depois: `npm run test` → 40/40; `typecheck`, `lint`, `build`, `format:check` → 0; `test:e2e` → 1/1. Notas: "endereço local" = `localhost`, `127.0.0.1`, `[::1]` e `host.docker.internal`; as regras das variáveis do CLI (`SUPABASE_SECRET_KEY`, `SUPABASE_DB_URL`) entram na T006.

## T003 — Cria client Supabase e mapeamento de erros

- **Status:** Concluída
- **Objetivo:** Ponto único de acesso e erros tipados.
- **Referências:** RF-001-02; plan §2
- **Dependências:** T002
- **Arquivos:** `src/core/errors/`, `src/infrastructure/supabase/`
- **Conclusão:**
  - Existe um só client, tipado com `Database`.
  - Cada código do plano vira o `AppError` correspondente.
  - A mensagem original não é exposta à tela.
- **Testes:** Unitários de cada código e de falha de rede.
- **Commit:** `feat(supabase): cria client tipado e mapeamento de erros [T003]`
- **Evidência:** `src/core/errors/`, `src/infrastructure/supabase/` (`client.ts`, `database.types.ts` gerado, testes), `package.json` (`@supabase/supabase-js`; script `db:types`). Red: imports inexistentes. Depois: `npm run test` → 57/57; `typecheck`, `lint`, `build`, `format:check` → 0; `test:e2e` → 1/1.

## T004 — Cria a tela de conexão

- **Status:** Concluída
- **Objetivo:** Mostrar se o Supabase responde.
- **Referências:** RF-001-18, RNF-001-01, RNF-001-02, RNF-001-04; spec §7; plan §2 e §3
- **Dependências:** T003
- **Arquivos:** `src/features/connection/`, `src/app/` (router, providers, ErrorBoundary)
- **Conclusão:**
  - Os cinco estados da spec §7 estão implementados.
  - A verificação desiste após 10 segundos.
  - A tela funciona por teclado e a 360 px.
- **Testes:** Unitário do use case; integração com MSW para sucesso, 401, 5xx, rede, tempo esgotado e nova tentativa (CA-001-11).
- **Commit:** `feat(connection): exibe estado da conexão com o Supabase [T004]`
- **Evidência:** `src/features/connection/`, `src/app/` (`App`, `AppProviders`, `router`, `ErrorBoundary`, `ErrorScreen`), `src/shared/ui/` (button, card, alert, skeleton), `src/styles/index.css`, `tsconfig.json`, `tests/e2e/connection.spec.ts` (substitui o smoke). Dependências: `react-router`, `@tanstack/react-query`, `radix-ui`, `msw`, `@testing-library/user-event`. Red: módulos inexistentes e 8 falhas de tela. Depois: `npm run test` → 71/71; `test:e2e` → 4/4 (abre, erro e recuperação por teclado, `/products`, 360 px); `typecheck`, `lint`, `build`, `format:check` → 0. Notas: `networkMode: always` evita carregamento infinito com o navegador offline; o pacote `cn` trazido pela CLI do shadcn foi removido em favor do `cn()` local. Contraste AA e leitor de tela não foram verificados por ferramenta.
- **Correção (23/12/2026, RNF-001-01, WCAG 1.4.11):** o anel de foco do `Button` não atingia 3:1. Arquivos: `src/shared/ui/button.tsx` (anel sem transparência no foco, em `destructive` e em `aria-invalid`) e `tests/e2e/focusContrast.spec.ts` (mede no Chromium o anel composto com o fundo, nas 6 variantes, com e sem `aria-invalid`, com o sistema em modo claro e escuro). Red: 24/24 medições abaixo de 3:1. Contraste antes → depois:

  | Caso | Claro | Escuro |
  | --- | --- | --- |
  | Foco (`default`, `outline`, `secondary`, `ghost`, `link`) | 1,98 → 4,88 | 1,98 → 4,88 |
  | `destructive` e qualquer variante com `aria-invalid` | 1,46 → 6,02 | 2,21 → 6,02 |

  Depois: `npx playwright test` → 6/6; `npm run test` → 121/121; `lint`, `typecheck`, `build`, `format:check` → 0. O teste mede o anel contra o fundo branco, não contra o próprio botão. Contraste de texto e leitor de tela continuam sem verificação por ferramenta.

## T005 — Configura o Supabase local e protege os privilégios padrão

- **Status:** Concluída
- **Objetivo:** Banco fechado por padrão e protegido por teste.
- **Referências:** RF-001-13, RN-001-02, RN-001-03, RN-001-05; plan §7
- **Dependências:** T001
- **Arquivos:** `supabase/config.toml`, `supabase/migrations/<timestamp>_harden_default_privileges.sql`, `supabase/tests/`, `package.json`
- **Conclusão:**
  - Cadastro público e login anônimo desativados no `config.toml`.
  - `supabase db reset` aplica tudo do zero.
  - Script `test:db` executa o pgTAP.
  - Cada regra de proteção detecta um objeto inseguro criado no teste.
- **Testes:** pgTAP: `anon` negado em leitura e escrita, `authenticated` negado sem `grant` e permitido com `grant` e policy (CA-001-05).
- **Commit:** `feat(database): restringe privilégios padrão e adiciona testes [T005]`
- **Evidência:** `supabase/config.jsonc`, `supabase/.gitignore`, `supabase/migrations/20261223202536_harden_default_privileges.sql`, `supabase/tests/01_default_privileges.test.sql`, `supabase/tests/02_security_guard.test.sql`, `package.json` (`supabase` 3.8.0; scripts `db:start`, `db:reset`, `db:lint`, `test:db`). Red: 10 de 11 falhas sem a migration. Depois: `npm run db:reset` → 0; `npm run test:db` → 19/19; `npm run db:lint` → sem erros em `public`. Auth local: `disable_signup=true`, `anonymous_users=false`. Desvios: a CLI 3.8.0 gera `config.jsonc` (não `config.toml`); o lint é limitado a `public` porque `extensions.apply_pg_net_grants`, da própria imagem, falha mesmo sem a nossa migration. Executada antes da T003 para os tipos saírem da CLI.

## T006 — Cria a base do CLI

- **Status:** Concluída
- **Objetivo:** Comandos com ajuda, erros claros e segredos protegidos.
- **Referências:** RF-001-06, RF-001-12, RN-001-01; plan §6
- **Dependências:** T002
- **Arquivos:** `cli/src/main.ts`, `cli/src/lib/`, `cli/src/commands/help.ts`, `package.json`
- **Conclusão:**
  - `help` e comando desconhecido funcionam com os códigos de saída do plano.
  - Cada comando valida só as variáveis que usa.
  - O filtro remove URL, senha codificada ou não e chave secreta.
- **Testes:** Unitários de argumentos, códigos de saída, porta 6543 recusada e filtro de segredos.
- **Commit:** `feat(cli): cria base de comandos administrativos [T006]`
- **Evidência:** `cli/src/` (`main.ts`, `commands/help.ts`, `commands/types.ts`, `lib/env.ts`, `lib/redact.ts` e testes), `config/runtimeConfig.ts` (`parsePublicValue`), `package.json` (`esbuild`; script `build:cli`, incluído no `build`). Red: módulos inexistentes. Depois: `npm run test` → 96/96; `typecheck`, `lint`, `build`, `format:check` → 0; `node dist-cli/cli.mjs help` → 0 e comando desconhecido → 2.

## T007 — Implementa a atualização do banco

- **Status:** Concluída
- **Objetivo:** Aplicar migrations de forma repetível e segura.
- **Referências:** RF-001-13, RF-001-14, RF-001-15, RF-001-16; plan §6 e §7; P2, P3
- **Dependências:** T005, T006
- **Arquivos:** `cli/src/commands/dbMigrate.ts`, `cli/src/lib/supabaseCli.ts`, `tests/docker/fixtures/`, `docs/sdd/project/architecture.md`
- **Conclusão:**
  - Aplica, repete sem efeito e simula com `--dry-run`.
  - A falha informa o arquivo e sai com código 1.
  - P2 e P3 estão resolvidas e registradas.
- **Testes:** Contra o Supabase local: repetição (CA-001-04), dado inicial editado e excluído (RF-001-16) e migration quebrada (CA-001-08).
- **Commit:** `feat(cli): aplica migrations pelo comando db migrate [T007]`
- **Evidência:** `cli/src/commands/dbMigrate.ts`, `cli/src/lib/supabaseCli.ts` e testes, `cli/src/main.ts`, `tests/docker/dbMigrate.test.ts`, `tests/docker/fixtures/`, `vitest.docker.config.ts`, `vite.config.ts`, `package.json` (script `test:docker`). Red: módulos inexistentes. Depois: `npm run test` → 105/105; `npm run test:docker` → 4/4 (simulação, repetição com dado editado e excluído, migration quebrada, migrations do projeto duas vezes); `typecheck`, `lint`, `build`, `format:check` → 0. P2 e P3 resolvidas. Os testes usam bancos descartáveis no Postgres local, via `docker exec`.

## T008 — Implementa o diagnóstico

- **Status:** Concluída
- **Objetivo:** Conferir a instalação e as travas de acesso.
- **Referências:** RF-001-20, RN-001-03; plan §6; P1
- **Dependências:** T006
- **Arquivos:** `cli/src/commands/doctor.ts`, `docs/sdd/project/architecture.md`
- **Conclusão:**
  - Mostra o resultado de cada verificação e o que corrigir.
  - Campo ausente resulta em "não verificado" e código 1.
  - P1 foi testada em projeto hospedado; sem acesso a um, a tarefa fica Bloqueada.
- **Testes:** Unitários com respostas simuladas: tudo certo, cadastro ativo, anônimo ativo, campo ausente e indisponível (CA-001-12).
- **Commit:** `feat(cli): adiciona diagnóstico da instalação [T008]`
- **Evidência:** Implementado: `cli/src/commands/doctor.ts` e teste, `cli/src/main.ts`, `tests/docker/doctor.test.ts`. Red: módulo inexistente. Depois: `npm run test` → 115/115; `npm run test:docker` → 5/5 (inclui o diagnóstico contra o Supabase local); `typecheck`, `lint`, `build`, `format:check` → 0. **P1 resolvida em 23/12/2026:** `doctor` no projeto hospedado → 5 `[ok]`, código 0 (executado pelo agente, com autorização do usuário, e também confirmado pelo usuário).

## T009 — Cria a imagem Docker

- **Status:** Concluída
- **Objetivo:** Entregar web e CLI em uma imagem.
- **Referências:** RF-001-04, RF-001-07, RF-001-08, RF-001-09, RF-001-10, RNF-001-03, RN-001-01; plan §4 e §5
- **Dependências:** T004, T007, T008
- **Arquivos:** `Dockerfile`, `.dockerignore`, `docker/Caddyfile`, `docker/entrypoint.sh`
- **Conclusão:**
  - Web e CLI funcionam na mesma imagem, sem root.
  - Versões fixadas e checksums conferidos.
  - Build concluído para `amd64` e `arm64` (CA-001-10).
  - `web` encerra com código diferente de zero se a configuração for inválida.
- **Testes:** Build nas duas arquiteturas e execução de `web` e `help`; na arquitetura não nativa, por emulação.
- **Commit:** `feat(docker): cria imagem única com web e CLI [T009]`
- **Evidência:** `Dockerfile`, `.dockerignore`, `docker/Caddyfile`, `docker/entrypoint.sh`, `cli/src/webConfig.ts` e teste, `package.json` (`build:cli`). Red: módulo `webConfig` inexistente. `docker build` `linux/arm64` e `linux/amd64` → 0, checksums OK. Nas duas imagens: `help` → 0; uid 1000; Supabase CLI 3.8.0 e Caddy 2.11.9; `/healthz` 200; `/config.js` e `/products` 200 `no-store`; asset inexistente 404; CSP e demais cabeçalhos presentes; `web` com chave secreta → 2. `db migrate` pela imagem contra o Supabase local → 0. Correção encontrada aqui: a CLI caía para conexão sem TLS; `db migrate` e `doctor` agora definem `PGSSLMODE=require` para host não local (commit `fix(cli)`; `npm run test` → 121/121).

## T010 — Cria o Docker Compose

- **Status:** Concluída
- **Objetivo:** Operar o sistema com comandos simples.
- **Referências:** RF-001-05, RF-001-06, RF-001-07, RN-001-01; plan §5
- **Dependências:** T009
- **Arquivos:** `compose.yaml`, `.env.example`
- **Conclusão:**
  - `docker compose up -d` sobe só o `web`.
  - `docker compose run --rm cli help` funciona.
  - O `web` não recebe variáveis secretas.
  - Alterar `WEB_PORT` muda a porta.
- **Testes:** Conferência de `docker compose config` com valores fictícios e do ambiente do `web`.
- **Commit:** `feat(docker): adiciona serviços web e cli ao Compose [T010]`
- **Evidência:** `compose.yaml`, `tests/docker/compose.test.ts`; `.env.example` já cobria as variáveis. `npm run test:docker` → 10/10: só o `web` sobe por padrão; `web` recebe apenas URL e chave pública; porta 8080 e `WEB_PORT`; `run --rm cli help`; container saudável com o Supabase inalcançável. Teste escrito depois do `compose.yaml` (arquivo de configuração, sem ciclo red). Usa `--env-file` temporário, sem ler `.env`.

## T011 — Testa o container de ponta a ponta

- **Status:** Concluída
- **Objetivo:** Comprovar os critérios de operação e segurança.
- **Referências:** RF-001-07, RF-001-08, RF-001-09, RF-001-18, RN-001-01, RN-001-04; plan §8
- **Dependências:** T010
- **Arquivos:** `tests/docker/`, `tests/e2e/`, `playwright.config.ts`, `package.json`
- **Conclusão:**
  - Script `test:docker` executa e limpa só o que criou.
  - Segredos fictícios não aparecem em arquivos, ambiente do `web`, logs ou camadas (CA-001-03).
  - A mesma imagem atende dois servidores simulados (CA-001-02, parte automática).
  - Recriar o container preserva um registro no Supabase local (CA-001-06).
  - CSP não bloqueia a aplicação.
- **Testes:** Playwright e scripts: CA-001-02, CA-001-03, CA-001-06, CA-001-07, CA-001-09 e CA-001-11.
- **Commit:** `test(docker): valida operação e isolamento de segredos [T011]`
- **Evidência:** `tests/docker/container.test.ts`, `compose.yaml` (`extra_hosts` no `cli`, para o Linux). `npm run test:docker` → 18/18: CA-001-02 (dois servidores simulados, mesmo ID de imagem), CA-001-03 (arquivos servidos, ambiente do `web`, logs, saída do CLI e camadas, com um `.env.cf3d-docker-test` fictício no contexto do build), CA-001-06, CA-001-07, CA-001-09, CA-001-11 e CSP sem violações. Os testes limpam containers, rede, banco e arquivos que criam; a imagem `controla-fluxo-3d:local` fica. Testes de comprovação escritos sobre código já pronto (sem ciclo red). Requer Supabase local e Chromium; executado só em macOS.

## T012 — Escreve o README

- **Status:** Concluída
- **Objetivo:** Permitir a instalação por quem só tem Docker.
- **Referências:** RF-001-17, RF-001-19, RN-001-03; plan §5 e §6
- **Dependências:** T010
- **Arquivos:** `README.md`
- **Conclusão:**
  - Cobre criação do projeto, chaves, session pooler, codificação da senha na URL, `.env`, `db migrate`, `doctor`, subida e atualização.
  - Ensina a desativar cadastro público e login anônimo.
  - Explica backup e restauração do banco e das fotos, com aviso de que o plano gratuito não tem backup automático.
  - Explica projeto pausado, plano pago e HTTPS por proxy.
  - Indica que o primeiro login depende da 002.
  - Tem seção separada para desenvolvimento.
- **Testes:** Executar os comandos documentados; testar backup e restauração no Supabase local.
- **Commit:** `docs(readme): documenta instalação e operação [T012]`
- **Evidência:** `README.md`, `.gitignore` e `.dockerignore` (`backup/`). Ensaio em clone temporário, contra o Supabase local: `build`, `db migrate`, `--dry-run`, `doctor` (5 `[ok]`), `help`, `up`, HTTP 200, `logs`, `down`. Backup e restauração do banco executados (com `PGSSLMODE=disable`, única diferença do texto); restauração com erro não alterou dados. Backup, exclusão e restauração de arquivo do Storage com `rclone` → OK. Não verificados: rótulos do painel do Supabase e o exemplo de proxy HTTPS.

## T013 — Valida a instalação em projeto hospedado

- **Status:** Concluída
- **Objetivo:** Aceite em ambiente real.
- **Referências:** CA-001-01, CA-001-02; P1
- **Dependências:** T011, T012
- **Arquivos:** `docs/sdd/specs/active/001-foundation-docker-supabase/tasks.md`, `docs/sdd/index.md`
- **Conclusão:**
  - Instalação feita só pelo README em projeto novo (CA-001-01).
  - A mesma imagem conecta em dois projetos (CA-001-02).
  - `db migrate` e `doctor` passam no projeto hospedado.
  - Evidências registradas sem chaves; status alterado para `in_validation`.
- **Testes:** Roteiro manual com o usuário, que cria os projetos e preenche o `.env`. O segundo pode ser temporário. Sem eles, a tarefa fica Bloqueada.
- **Commit:** `docs(specs): registra validação da fundação [T013]`
- **Evidência:** 23/12/2026. **Confirmado pelo usuário (manual):** instalação pelo README em projeto novo, com `db migrate` e a tela "Conectado ao Supabase" (CA-001-01); a mesma imagem em um segundo projeto, trocando o `.env` (CA-001-02); chave errada exibe "chave recusada" (P5); `doctor` com 5 `[ok]`. **Executado pelo agente**, com autorização, no projeto do `.env` atual: `doctor` → 0; `db migrate --dry-run` → 0, banco em dia; `web` saudável (`/healthz` 200) apontando para `supabase.co`.

## Rastreabilidade

| Critério | Tarefas | Critério | Tarefas |
| --- | --- | --- | --- |
| CA-001-01 | T013 | CA-001-07 | T002, T011 |
| CA-001-02 | T011, T013 | CA-001-08 | T007 |
| CA-001-03 | T011 | CA-001-09 | T011 |
| CA-001-04 | T007 | CA-001-10 | T009 |
| CA-001-05 | T005 | CA-001-11 | T004, T011 |
| CA-001-06 | T011 | CA-001-12 | T008 |
