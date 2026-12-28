# Constituição — controla-fluxo-3d

Regras permanentes do projeto. Decisões (`D…`) e pendências (`P…`) estão em [`project/architecture.md`](project/architecture.md); o catálogo de specs, em [`index.md`](index.md).

## 1. Produto

Sistema web para calcular custo e preço de peças impressas em 3D, manter um catálogo de produtos e registrar vendas. Todos os usuários ativos compartilham um único conjunto de dados, sem papéis.

As fontes de entrada são [`docs/prompts/specs/`](../prompts/specs/README.md) e o prompt original. Elas dizem o que o sistema deve fazer; o planejamento de cada spec fica em `docs/sdd/specs/`. Em conflito com o prompt original, valem as decisões `D…`: persistência no Supabase Cloud, sem LocalStorage e sem API própria.

## 2. Stack

| Responsabilidade | Tecnologia |
| --- | --- |
| Linguagem e UI | TypeScript `strict`, React, Vite, alias `@/` |
| Componentes | Tailwind CSS, shadcn/ui, `lucide-react` |
| Rotas | React Router |
| Estado de servidor / UI global | TanStack Query / Zustand |
| Formulários e validação | React Hook Form, Zod |
| Dados, login e arquivos | Supabase Cloud via `@supabase/supabase-js` |
| Entrega | Uma imagem Docker com web (Caddy) e CLI (Node) |
| Testes | Vitest, Testing Library, MSW, Playwright, pgTAP |
| Qualidade | ESLint, Prettier, Husky, lint-staged |

Uma dependência só é instalada na spec que passa a usá-la. As versões ficam fixadas no lockfile e no `Dockerfile`.

## 3. Arquitetura

- Organização por feature: `domain/`, `data/` e `presentation/`.
- A dependência entre features tem um só sentido. Quando uma tela precisa mostrar algo de quem depende dela, o roteador encaixa (D68): `simulations` não importa `products`.
- `domain/` contém funções puras e não importa React, Supabase nem código de tela. Regra financeira mora ali.
- Decimais são comparados, somados e divididos só por `core/decimalMath` (D37).
- Custo, preço, taxas e lucro vêm só de `features/pricing/domain` (D50). Tela e feature não refazem essas contas.
- O client Supabase só é usado em `data/` e em `infrastructure/`.
- A página recebe entidade mapeada, nunca a linha crua do banco.
- Filtros, ordenação e paginação ficam na URL.
- Soma ou classificação sobre o conjunto todo acontece no banco, por função de leitura; nenhuma lista é baixada para somar (D75).

## 4. Configuração e segredos

- O web recebe a configuração **em tempo de execução**, por `/config.js`. Não se usa `VITE_*`, porque o Vite fixaria o valor na imagem (D13).
- O navegador só conhece `SUPABASE_URL` e `SUPABASE_PUBLISHABLE_KEY`.
- `SUPABASE_SECRET_KEY` e `SUPABASE_DB_URL` existem só no serviço `cli`.
- Segredos não entram no Git, nas camadas da imagem, em logs, em mensagens de erro nem em argumentos digitados pelo usuário.
- Cada serviço do Compose declara as próprias variáveis. `env_file` geral é proibido.
- Desenvolvimento e testes nunca usam o banco de produção.

## 5. Banco e segurança

- O banco é a fronteira de segurança. Esconder um botão ou uma rota não é proteção.
- Toda mudança passa por migration versionada em `supabase/migrations/`. Migration já aplicada em produção não é editada.
- Mudar uma tabela do backup (coluna nova, removida ou de outro tipo) exige nova versão do arquivo e uma etapa de conversão em `features/backup/domain/convert.ts`. Tabela nova entra em `private.backup_tables()` ou na lista de exceções do pgTAP (D89).
- Toda tabela exposta tem RLS, policy por operação `to authenticated` e `grant` explícito. `update` leva `using` e `with check`.
- `anon` não recebe acesso a tabelas, views, funções nem arquivos.
- Views usam `security_invoker = true`.
- Arquivos ficam em bucket privado, com policy por operação; são baixados com login e nunca sobrescritos. Cada envio tem `id` novo, e o antigo só sai depois da gravação (D66, D67).
- Histórico que não pode ser contornado é gravado por trigger, sem `insert` para usuários (D65).
- Funções são `security invoker`. `security definer` exige justificativa, `search_path` vazio, checagem de permissão e `execute` revogado de `public` e `anon`.
- Escrita em mais de uma tabela é atômica, por função `rpc`.
- Dados iniciais de produção são inseridos pela migration da spec dona da tabela. `supabase/seed.sql` serve só ao desenvolvimento.
- Dinheiro nunca é `float`. Simulação, produto e venda guardam retrato dos valores. Editar um retrato usa os valores salvos; cadastro atual só entra por escolha do usuário (D60).
- Venda grava totais e rateio por item em centavos; quem soma usa essas colunas e não refaz fórmula (D70).

### Padrão das tabelas de cadastro

```sql
id uuid primary key default gen_random_uuid(),
version integer not null default 1,
created_at timestamptz not null default now(),
updated_at timestamptz not null default now(),
created_by uuid references public.profiles (id) on delete restrict,
updated_by uuid references public.profiles (id) on delete restrict

create trigger <tabela>_track before insert or update on public.<tabela>
  for each row execute function private.track_record();
```

- Autoria, datas e versão são do banco; o que o navegador enviar é sobrescrito (D31). Autor nulo é "Sistema" (D33).
- Toda alteração filtra por `id` **e** `version`. Zero linhas passa por `resolveMissedWrite`: conflito ou registro inexistente (D32).
- Escrita em várias tabelas: uma `rpc` por operação, `security invoker`, que recebe a versão esperada e bloqueia o pai com `for update`. Erros `CF001` (conflito) e `CF002` (inexistente). Tabela filha usa a versão do pai.
- A `rpc` de gravação devolve só o `id`, e a tela relê o registro: um `select` encadeado veria as linhas filhas antigas (D39).
- Decimais são lidos com `coluna::text` e gravados como texto, convertendo o tipo gerado em `data/` (D34).

## 6. Interface

- Textos em pt-BR, moeda BRL, sistema métrico e fuso `America/Sao_Paulo`.
- Toda tela com dados prevê carregando, vazio, erro com nova tentativa e sucesso.
- Ação destrutiva exige confirmação; formulário alterado avisa antes de sair.
- Acessibilidade WCAG AA e uso completo por teclado.
- A CSP não é afrouxada por biblioteca (D36). Diálogo ou gaveta nova usa `ScrollLockOverlay`; menu suspenso é não modal.
- `dangerouslySetInnerHTML` é proibido.
- O título e a ação principal de cada página vão em `PageHeader`.
- Valores são exibidos por `shared/lib/format`; não informado é `—`, nunca `0`.

**Listagens**

- `useListParams` guarda busca, filtros, ordenação e página no endereço; só ordenações da lista permitida chegam ao banco.
- `DataTable` cuida dos quatro estados, da paginação de 20 itens, dos cartões no celular e da página além do fim.
- No servidor: `.range()`, `count: 'exact'`, `id` como desempate e `escapeSearch` na busca. Página além do fim é `PGRST103` ou lista vazia. Totais vêm de view ou `rpc`, nunca somados na tela.
- Lista usa `placeholderData: keepPreviousData` e `staleTime` de 30 s.

**Formulários**

- `useRecordForm` cuida de envio duplo, foco no erro, conflito, registro excluído e aviso de sucesso só depois da resposta.
- O formulário aberto guarda os valores e a versão da abertura; um refetch não os troca.
- `UnsavedChangesGuard`, `ConflictDialog` e `ConfirmDialog` (com o nome do registro e a consequência).
- Campos: `MoneyInput`, `PercentInput`, `WeightInput`, `PowerInput` e `DurationInput`, validados por `decimalField` e `durationField`. Data usa `DateInput` (campo nativo, D44) com `dateField`; "hoje" é o de São Paulo (`todayInSaoPaulo`).
- Peças comuns de cadastro em `shared/ui`: `QueryState`, `RecordNotFound`, `ActionFailure`, `FilterSelect`, `Badge`, `DecimalField`, `FormSection` e `DetailSection`.
- Um formulário por rota: o roteador só mantém um bloqueio de saída por vez (D49).
- Abas de uma área usam `SectionNav` (`shared/ui/section-nav`); listas paginadas usam `fetchPage` (`infrastructure/supabase/page`).
- `23503` ao gravar é `MISSING_REFERENCE` (`asMissingReference`, no repositório); ao excluir, `IN_USE` (D43).
- Sucesso usa `notify`; erro nunca aparece só em aviso temporário.
- O cadastro de referência está em `src/testing/sample/` e não vai para a imagem.

**Relatórios e exportação**

- `reports` depende das outras features, e nenhuma depende dele; todos os relatórios somam o mesmo recorte no banco, `private.report_items` (D78).
- Em `rpc` que devolve tabela, a coluna que ordena precisa estar no `select` (P28). No `DataTable`, a coluna que ordena precisa de `accessorFn` ou `accessorKey`.
- Leitura completa usa `fetchAll` (`infrastructure/supabase/page`): ou vem tudo, ou falha (D80). CSV sai de `shared/lib/csv` e é baixado por `shared/lib/download` (D81).
- Vários filtros de uma vez mudam com `setFilters`; cada tela usa uma só instância de `useListParams`.

## 7. Testes

- Regra de negócio, mapper e schema: teste unitário.
- Página: teste de integração com MSW.
- Policy, constraint e função: pgTAP com acesso permitido **e** negado.
- Fluxo crítico: Playwright.
- Teste ignorado não conta como evidência.

## 8. Convenções

- Documentos e conversas em pt-BR. Código, rotas, arquivos, tabelas e logs em inglês; banco em `snake_case`.
- Conventional Commits, com escopo em inglês e descrição em pt-BR.
- Pastas `NNN-slug` e branches `feat/NNN-slug`.
- IDs: `RF-NNN-xx`, `RNF-NNN-xx`, `RN-NNN-xx`, `CA-NNN-xx`.

## 9. Documentação SDD

1. Antes de abrir uma spec, leia o `index.md` e, conforme a necessidade, esta constituição e o `project/architecture.md`.
2. Spec nova nasce em `docs/sdd/specs/active/NNN-slug/`, com a numeração de `docs/prompts/specs/`.
3. Spec arquivada é histórico, não requisito vigente. O que ainda vale é reafirmado na spec nova.
4. Mudança em funcionalidade ativa estende a spec dela. Mudança em funcionalidade arquivada gera spec nova, que cita a antiga e diz o que substitui.
5. O `index.md` é atualizado ao criar a funcionalidade e a cada mudança de status, só com o vocabulário definido nele.
6. Só o `spec-react-archive` move pastas para `archive/` e atribui `completed`.
