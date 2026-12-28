# Tarefas — 011

**Status final:** `completed` · **Concluída e arquivada em:** 24/12/2026, depois da reexecução das validações pelo `spec-react-archive`.

**Validação do arquivamento (24/12/2026, sobre `0fe72ee`):** `format:check`, `lint`, `typecheck` e `build` sem falhas; `test` 2116/2116; `test:e2e` 63/63; no Supabase local, `db:reset` com as 14 migrations, `db:lint` sem apontamentos, `test:db` 744/744 e tipos gerados iguais aos versionados; `test:docker` 87/87. Nenhum teste desabilitado. Antes do `db:reset`, o `test:db` teve 2 falhas (09 e 10), porque os cadastros iniciais do banco local já tinham sido editados.

**Ressalvas:** nada foi conferido em projeto Supabase hospedado; a P20 (`DecimalInput`) e a P27 (`useListParams`) continuam abertas e valem para os campos decimais e os filtros de vendas.

Requisitos em [`spec.md`](spec.md) e projeto em [`plan.md`](plan.md).

**Pré-requisito:** 010 validada. Um commit por tarefa, na branch `feat/011-sales`. Status possíveis: Pendente, Em andamento, Bloqueada e Concluída. Registre em cada tarefa os arquivos alterados, os comandos executados e os resultados.

Toda tarefa termina com `lint`, `typecheck`, `format:check` e `test` sem falhas. Tarefa com migration também exige `db:reset`, `db:lint`, `test:db` e `db:types`.

Nenhuma tarefa mostra botão ou link para algo que ainda não funciona.

## T001 — Cria as tabelas e funções de vendas

- **Status:** Concluída
- **Objetivo:** Guardar vendas e itens, com as regras de situação e acesso no banco.
- **Referências:** RF-011-10, RF-011-15, RF-011-17, RF-011-18, RN-011-21 a RN-011-23, RN-011-25, RN-011-26, CA-011-08, CA-011-09, CA-011-11, CA-011-13, CA-011-15, spec §3 e §5; plan §3, D69 a D74, P26
- **Dependências:** nenhuma
- **Arquivos:** `supabase/migrations/<timestamp>_create_sales.sql`, `supabase/tests/15_sales.test.sql`, `src/infrastructure/supabase/database.types.ts`, `docs/sdd/project/architecture.md`, `docs/sdd/index.md`
- **Conclusão:**
  - Venda e itens são gravados juntos ou nada é gravado.
  - P26 resolvida. D69 a D74, P25, P26 e a nota da P12 registradas; status da 011 alterado para `in_progress` no índice.
- **Testes:** pgTAP de cada constraint; soma de itens diferente da venda, lista vazia e 101 itens recusados; item inválido desfaz a venda; `CF001` e `CF002`; número único e não reutilizado após exclusão; cancelada não muda, concluída não volta a pendente, conclusão com data futura recusada e pendente futura aceita; excluir pendente e cancelada, e concluída sem efeito; item gravado fora da função recusado; produto e canal em uso não excluídos; `sales_totals` com cada filtro, todos juntos e produto em duas linhas; `product_sales_summary` só com concluídas; cada operação permitida a usuário ativo e negada a `anon` e a conta desativada; `02_security_guard` passando.
- **Commit:** `feat(database): cria vendas e itens [T001]`
- **Evidência:**
  - Arquivos: `supabase/migrations/20261224235825_create_sales.sql`, `supabase/tests/15_sales.test.sql`, `database.types.ts`, `architecture.md`, `index.md`.
  - `db:reset`, `db:lint` (sem apontamentos), `test:db` (15 arquivos, sem falha), `db:types`, `typecheck`, `lint`, `format:check` e `test` (142 arquivos, 1902 testes): todos passaram.
  - `gross` e `net` sem `check` de não negativo próprio: decorrem de `discount >= 0`, `discount <= gross` e das igualdades. O preço negativo é sempre barrado antes por um limite do desconto; o `check` dele é conferido por `col_has_check`.
  - Com os dados locais restaurados do backup, 09 e 10 tinham uma falha cada; depois do `db:reset`, passaram.

## T002 — Calcula a venda e o rateio

- **Status:** Concluída
- **Objetivo:** Ter as contas da venda no motor, com soma sempre exata.
- **Referências:** RF-011-03 a RF-011-06, RN-011-01 a RN-011-15, CA-011-01, CA-011-03, RNF-011-02; plan §4, D69
- **Dependências:** nenhuma
- **Arquivos:** `src/features/pricing/domain/{sale,allocate}.ts` e testes
- **Conclusão:** O exemplo de referência é reproduzido valor a valor, e nenhuma função existente do motor muda.
- **Testes:** Unitários do exemplo com taxa por pedido e por unidade; `allocate` com empate, base zero, um item, 100 itens e total menor que o número de itens; desconto em R$ e em %, de 100% e acima do bruto; preço zero; prejuízo; margem não aplicável; cada campo ausente ou inválido.
- **Commit:** `feat(pricing): calcula a venda e o rateio por item [T002]`
- **Evidência:**
  - Arquivos: `pricing/domain/{sale,allocate}.ts` e testes; `core/decimalMath.ts` ganha `divideWithRemainder`; `validation.ts` só exporta `createReader`, agora genérico no campo.
  - `typecheck`, `lint`, `format:check` e `test` (144 arquivos, 1939 testes): todos passaram.

## T003 — Define o retrato da venda

- **Status:** Concluída
- **Objetivo:** Ter em funções puras o que é preservado, trocado, atualizado e copiado.
- **Referências:** RF-011-16, RN-011-16 a RN-011-20, RN-011-24, RN-011-25, RN-011-27, RN-011-28, CA-011-05, CA-011-12, CA-011-16; plan §4
- **Dependências:** T002
- **Arquivos:** `src/features/sales/domain/{entities,saleDraft,snapshot,refresh,copySale}.ts`, `src/features/products/domain/entities.ts`, `src/testing/sales/fixtures.ts` e testes
- **Conclusão:** O `domain/` não importa React, Supabase nem código de tela.
- **Testes:** Unitários: salvar sem mudança devolve valores idênticos; trocar um item só muda ele; trocar canal descarta taxas ajustadas; atualizar muda custos e taxas, e mantém preço praticado, desconto e extras; sem diferença; canal sem configuração; cópia com valores atuais, produto inativo e canal arquivado; mesmo produto em duas linhas.
- **Commit:** `feat(sales): define o retrato da venda [T003]`
- **Evidência:**
  - Arquivos: `sales/domain/{entities,saleDraft,snapshot,refresh,copySale}.ts` e testes, `SellableProduct` em `products/domain/entities.ts`, `src/testing/sales/fixtures.ts`.
  - "Atualizar valores" muda custos, preços de referência, lucro estimado e taxas; nome e SKU do retrato ficam (RN-011-20).
  - `typecheck`, `lint`, `format:check` e `test`: todos passaram.

## T004 — Acessa vendas no Supabase

- **Status:** Concluída
- **Objetivo:** Repositórios tipados, com erros traduzidos.
- **Referências:** RF-011-01, RF-011-08 a RF-011-10, RN-011-23, RN-011-26, CA-011-10, CA-011-14, RNF-011-02, RNF-011-03; plan §5, §6 e P25
- **Dependências:** T001, T003
- **Arquivos:** `src/features/sales/{domain/SaleRepository.ts,data/*}`, `src/features/sales/presentation/{saleKeys,useSales}.ts`, `src/features/products/{domain/ProductRepository.ts,data/*,presentation/{productKeys,useProducts}.ts}`, `src/testing/sales/*`, `docs/sdd/project/architecture.md` e testes
- **Conclusão:** P25 resolvida contra o banco local, ou trocada pela alternativa do plano.
- **Testes:** Mapper com decimais exatos; com MSW, cada filtro sozinho e juntos, página além do fim e totais; cada gravação com sucesso, conflito, excluída e item inexistente; exclusão sem linha afetada; vendáveis por busca, só ativos, e por `id`, com inativos.
- **Commit:** `feat(sales): acessa vendas [T004]`
- **Evidência:**
  - Arquivos: `sales/{domain/SaleRepository.ts,data/*,presentation/{saleKeys,useSales}.ts}`, resumos e filtros em `sales/domain/entities.ts`, `sellable`/`sellableByIds` em `products`, `testing/sales/{fakeServer,msw}.ts`, `architecture.md`.
  - P25 resolvida com um teste temporário do repositório contra o Supabase local (depois removido).
  - Os hooks de gravação ficam para a T007 e a T008, junto das telas que os testam.
  - `typecheck`, `lint`, `format:check` e `test`: todos passaram.

## T005 — Lista as vendas com filtros e totais

- **Status:** Concluída
- **Objetivo:** Encontrar vendas e ver os totais do filtro.
- **Referências:** RF-011-08 a RF-011-10, RN-011-21, RN-011-26, CA-011-06, CA-011-07, CA-011-10, RNF-011-01, RNF-011-03; plan §6 e §7
- **Dependências:** T004
- **Arquivos:** `src/app/router.tsx`, `src/features/sales/presentation/{SaleListPage,SaleTotals,SaleFilters,saleColumns}.tsx`, `src/features/sales/presentation/{form/ProductPicker.tsx,labels.ts}`, `src/shared/lib/{listParams,useListParams}.ts` (só se necessário) e testes
- **Conclusão:** Filtros e página sobrevivem a recarregar. A tela não oferece "Nova venda" até a T007.
- **Testes:** Integração com MSW dos quatro estados; filtros combinados no endereço, inválidos ignorados e período invertido; aviso do filtro por produto; concluídas e pendentes separadas, sem canceladas; falha só nos totais; margem não aplicável; cartões no celular; `ProductPicker` por teclado e leitor de tela.
- **Commit:** `feat(sales): lista as vendas com filtros e totais [T005]`
- **Evidência:**
  - Arquivos: `sales/presentation/{SaleListPage,SaleTotals,SaleFilters,saleColumns}.tsx`, `form/ProductPicker.tsx`, `labels.ts`, `app/router.tsx`, `testing/sales/app.ts` e testes.
  - Fora da lista de arquivos: `DateFilter` movido para `shared/ui/date-filter.tsx` (para `sales` não importar de `simulations`), `DataTable` ganhou `noResultsTitle` opcional e `routes.test.tsx` deixou de esperar `/sales` em construção.
  - O filtro de produto busca pela lista de produtos (que inclui inativos). `useListParams` não precisou mudar.
  - `typecheck`, `lint`, `format:check`, `test` (152 arquivos, 2012 testes) e `build`: todos passaram.

## T006 — Mostra o detalhe da venda

- **Status:** Concluída
- **Objetivo:** Consultar todos os valores salvos.
- **Referências:** RF-011-05, RF-011-11, RN-011-16, RN-011-21, CA-011-04, CA-011-06, RNF-011-01; plan §7
- **Dependências:** T005
- **Arquivos:** `src/app/router.tsx`, `src/features/sales/presentation/{SaleDetailPage,saleColumns}.tsx` e testes
- **Conclusão:** O detalhe mostra só o que está salvo na venda, sem consultar cadastro.
- **Testes:** Integração com MSW: um e vários itens; as duas formas de taxa; desconto em %; prejuízo; recebido zero; cancelada com e sem motivo; autor "Sistema"; inexistente; erro e nova tentativa.
- **Commit:** `feat(sales): mostra o detalhe da venda [T006]`
- **Evidência:**
  - Arquivos: `sales/presentation/{SaleDetailPage,SaleValues}.tsx`, `saleColumns.tsx`, `labels.ts`, `app/router.tsx` e testes.
  - `SaleValues` é comum ao detalhe e ao resumo do formulário (T007). O número na lista agora leva ao detalhe.
  - Teste e implementação foram escritos no mesmo passo: o Red não foi observado em separado nesta tarefa.
  - `typecheck`, `lint`, `format:check`, `test` e `build`: todos passaram.

## T007 — Registra e edita vendas

- **Status:** Concluída
- **Objetivo:** Criar e corrigir uma venda vendo o lucro antes de salvar.
- **Referências:** RF-011-01 a RF-011-07, RF-011-12, RN-011-11, RN-011-12, RN-011-17 a RN-011-19, RN-011-22, RN-011-25, RN-011-27, CA-011-02, CA-011-03, CA-011-05, CA-011-14, RNF-011-01; plan §7 e §8
- **Dependências:** T006
- **Arquivos:** `src/app/router.tsx`, `src/features/sales/presentation/{NewSalePage,EditSalePage,SaleListPage,SaleDetailPage}.tsx`, `src/features/sales/presentation/form/*` e testes
- **Conclusão:** "Nova venda" e "Editar" aparecem e funcionam.
- **Testes:** Unitários do schema por campo da spec §5. Integração com MSW: um e vários itens, repetido e removido; canal padrão; troca de canal; desconto nas duas formas e equivalente; explicação da taxa; prejuízo confirmado e desistido; pendente com data futura e concluída recusada; editar só a observação envia os mesmos valores; item inativo mantido; refetch não troca o que está aberto; cancelada pelo endereço; conflito, excluída, falha de rede e saída sem salvar.
- **Commit:** `feat(sales): registra e edita vendas [T007]`
- **Evidência:**
  - Arquivos: `sales/presentation/{NewSalePage,EditSalePage,SaleListPage,SaleDetailPage}.tsx`, `form/{SaleForm,ItemFields,FeeFields,SaleSummary,ProductPicker}.tsx`, `form/{schema,values}.ts`, `app/router.tsx` e testes.
  - Fora da lista de arquivos: `discountShare` no motor (o "desconto equivalente" é conta e fica em `pricing`, D50), `useActiveChannels` em `channels` e `isRealDate` exportada de `fieldSchemas`.
  - Na edição de concluída o campo "Situação" não aparece.
  - Red observado no schema e no motor; na integração da tela, os testes foram escritos antes, mas só rodados depois da implementação.
  - `typecheck`, `lint`, `format:check`, `test` e `build`: todos passaram.

## T008 — Conclui, cancela e exclui vendas

- **Status:** Concluída
- **Objetivo:** Mudar a situação com clareza do efeito.
- **Referências:** RF-011-13 a RF-011-15, RN-011-20 a RN-011-22, CA-011-06 a CA-011-08, CA-011-12, CA-011-14, RNF-011-01; plan §5 e §7
- **Dependências:** T007
- **Arquivos:** `src/features/sales/presentation/{SaleActions,CompleteDialog,CancelDialog,SaleDetailPage}.tsx` e testes
- **Conclusão:** Cada situação mostra só as ações permitidas.
- **Testes:** Integração com MSW: concluir sem e com atualização, sem diferença, com prejuízo e data futura; falha ao buscar os cadastros; cancelar com e sem motivo e desistir; excluir pendente e cancelada; concluída sem "Excluir"; concluída por outra pessoa antes da exclusão; conflito; teclado e foco.
- **Commit:** `feat(sales): conclui, cancela e exclui vendas [T008]`
- **Evidência:**
  - Arquivos: `sales/presentation/{SaleActions,CompleteDialog,CancelDialog,SaleDetailPage}.tsx`, `SaleChanges.tsx` (a tabela de diferenças), `useSales.ts` e testes.
  - Red observado: os 18 testes falharam antes da implementação.
  - `typecheck`, `lint`, `format:check`, `test` e `build`: todos passaram.

## T009 — Duplica uma venda

- **Status:** Concluída
- **Objetivo:** Repetir uma venda com valores atuais.
- **Referências:** RF-011-16, RN-011-24, CA-011-16; plan §4 e §7
- **Dependências:** T008
- **Arquivos:** `src/features/sales/presentation/{NewSalePage,SaleActions}.tsx`, `src/features/sales/presentation/form/*` e testes
- **Conclusão:** "Duplicar" aparece no detalhe, inclusive de cancelada, e nada é gravado até salvar.
- **Testes:** Integração com MSW: valores atuais e campos vazios; produto inativo trocado e removido; canal arquivado; original inalterada; inexistente e identificador inválido.
- **Commit:** `feat(sales): duplica uma venda [T009]`
- **Evidência:**
  - Arquivos: `sales/presentation/{NewSalePage,SaleActions}.tsx`, `form/{SaleForm,ItemFields,FeeFields,ProductPicker,schema}.ts(x)`, `labels.ts` e testes.
  - Red observado: os 9 testes falharam antes da implementação.
  - Item ou canal indisponível mostra o aviso já na abertura, e o envio leva o foco até ele.
  - `typecheck`, `lint`, `format:check`, `test` e `build`: todos passaram.

## T010 — Integra vendas aos produtos

- **Status:** Concluída
- **Objetivo:** Mostrar o resultado de cada produto e proteger os vendidos.
- **Referências:** RF-011-17, RF-011-18, RN-011-21, RN-011-26, CA-011-06, CA-011-11; plan §1, §7 e D73
- **Dependências:** T005
- **Arquivos:** `src/app/router.tsx`, `src/features/sales/presentation/product/ProductSales.tsx`, `src/features/products/presentation/{ProductDetailPage,ProductActions}.tsx`, `src/shared/ui/action-failure.tsx` e testes
- **Conclusão:** Nenhum arquivo de `products` importa `sales`; as telas que usam "Arquivar" não mudam.
- **Testes:** Integração com MSW: resumo com vendas, vazio e erro sem afetar o detalhe; link com o filtro; exclusão recusada com "Inativar" em ativo e sem ele em inativo; foto mantida quando a exclusão é recusada.
- **Commit:** `feat(products): mostra as vendas e protege produtos vendidos [T010]`
- **Evidência:**
  - Arquivos: `sales/presentation/product/ProductSales.tsx`, `products/presentation/{ProductDetailPage,ProductActions}.tsx`, `shared/ui/action-failure.tsx`, `app/router.tsx`, `testing/products/app.ts` e testes.
  - Red observado: os 7 testes falharam antes da implementação.
  - Nenhum arquivo de `features/products` importa `features/sales`.
  - `typecheck`, `lint`, `format:check`, `test` e `build`: todos passaram.

## T011 — Valida os fluxos no navegador

- **Status:** Concluída
- **Objetivo:** Provar os fluxos completos em navegador real.
- **Referências:** CA-011-01 a CA-011-03, CA-011-05 a CA-011-07, CA-011-10 a CA-011-12, CA-011-16, RNF-011-01; plan §9
- **Dependências:** T009, T010
- **Arquivos:** `tests/e2e/sales.spec.ts`, `tests/e2e/fakeSupabase.ts`, `src/testing/sales/*`
- **Conclusão:** `test:e2e` sem falhas e sem teste ignorado.
- **Testes:** Login e venda do exemplo de referência; pendente até concluir, cancelar e excluir; duplicar; filtros e recarregar; produto vendido inativado e ausente da busca. Registro só pelo teclado e telas em 360 px sem rolagem lateral.
- **Commit:** `test(sales): valida as vendas no navegador [T011]`
- **Evidência:**
  - Arquivos: `tests/e2e/{sales.spec.ts,fakeSupabase.ts}`, `testing/products/fakeServer.ts` (recusa excluir produto vendido) e `project/architecture.md` (P27).
  - `test:e2e`: 63 testes passaram; os 8 de vendas também passaram com `--repeat-each=3`.
  - Na primeira execução, 2 falharam: o desconto preenchido por cima de um valor formatado acrescenta (P20, pendência anterior) e um filtro escolhido antes do redesenho apaga o anterior (P27, registrada agora). Os testes contornam os dois com foco explícito e espera; nenhum foi corrigido aqui.
  - `typecheck`, `lint`, `format:check` e `test`: todos passaram.

## T012 — Valida na imagem e documenta

- **Status:** Concluída
- **Objetivo:** Provar valores e proteção no banco real e registrar o uso.
- **Referências:** CA-011-04, CA-011-08 a CA-011-11, CA-011-13 a CA-011-15, RN-011-16, RNF-011-02, RNF-011-04; plan §9 e §11
- **Dependências:** T011
- **Arquivos:** `tests/docker/sales.test.ts`, `README.md`, `docs/sdd/constitution.md`, `docs/sdd/project/architecture.md`, `docs/sdd/index.md`
- **Conclusão:**
  - `build`, `test:e2e` e `test:docker` sem falhas.
  - O README explica a área e avisa que a imagem nova exige `db migrate`.
  - A constituição recebe só regras permanentes novas.
  - Status da 011 alterado para `in_validation` no índice.
- **Testes:** Com Supabase local: venda idêntica após recalcular o produto, mudar preço e taxas do canal; totais iguais à soma das vendas; edição concorrente; exclusão de concluída, alteração de cancelada e exclusão de produto vendido por chamada direta; conta desativada; CSP sem violação.
- **Commit:** `test(sales): valida as vendas na imagem e documenta a área [T012]`
- **Evidência:**
  - Arquivos: `tests/docker/sales.test.ts`, `README.md`, `constitution.md` (uma regra: D70), `index.md` e `spec.md` (`in_validation`). `architecture.md` já tinha D69–D74 (T001) e P27 (T011).
  - `db:reset`, `db:lint` (sem achados), `test:db` (744, PASS), `db:types` (sem diferença), `typecheck`, `lint`, `format:check`, `test` (2116), `build`, `test:e2e` (63) e `test:docker` (87): todos passaram.
  - Tudo contra o Supabase local; o projeto hospedado não foi tocado.

## Cobertura

| Requisitos | Tarefas |
| --- | --- |
| RF-011-01, RF-011-02, RF-011-07, RF-011-12 | T004, T007 |
| RF-011-03 a RF-011-06 | T002, T006, T007 |
| RF-011-08 a RF-011-10 | T001, T004, T005 |
| RF-011-11 | T006 |
| RF-011-13 a RF-011-15 | T001, T008 |
| RF-011-16 | T003, T009 |
| RF-011-17, RF-011-18 | T001, T010 |
| RN-011-01 a RN-011-15 | T002, T007 |
| RN-011-16 a RN-011-20 | T003, T006 a T008, T012 |
| RN-011-21 a RN-011-23 | T001, T004 a T008, T010 |
| RN-011-24, RN-011-25 | T001, T003, T007, T009 |
| RN-011-26 | T001, T004, T005, T010 |
| RN-011-27, RN-011-28 | T003, T007 |
| RNF-011-01 a RNF-011-04 | T002, T004 a T008, T011, T012 |
| CA-011-01 a CA-011-03 | T002, T007, T011 |
| CA-011-04, CA-011-05 | T003, T006, T007, T011, T012 |
| CA-011-06 a CA-011-09 | T001, T005, T006, T008, T010 a T012 |
| CA-011-10, CA-011-11 | T001, T004, T005, T010 a T012 |
| CA-011-12 | T003, T008, T011 |
| CA-011-13 a CA-011-15 | T001, T004, T007, T008, T012 |
| CA-011-16 | T003, T009, T011 |
