# Tarefas — 010

**Status final:** `completed` · **Concluída e arquivada em:** 24/12/2026, depois da reexecução das validações pelo `spec-react-archive`.

**Validação do arquivamento (24/12/2026, sobre `f29131e`):** `format:check`, `lint`, `typecheck` e `build` sem falhas; `test` 1902/1902; `test:e2e` 55/55; no Supabase local, `db:reset` com as 13 migrations, `db:lint` sem apontamentos, `test:db` 626/626 e tipos gerados iguais aos versionados; `test:docker` 78/78. Nenhum teste desabilitado.

**Ressalvas:** nada foi conferido em projeto Supabase hospedado; a P20 (`DecimalInput`) continua aberta e vale para custo e preço do produto; o CA-010-06 foi transferido para a 011.

Requisitos em [`spec.md`](spec.md) e projeto em [`plan.md`](plan.md).

Um commit por tarefa, na branch `feat/010-products`. Status possíveis: Pendente, Em andamento, Bloqueada e Concluída. Registre em cada tarefa os arquivos alterados, os comandos executados e os resultados.

Toda tarefa termina com `lint`, `typecheck`, `format:check` e `test` sem falhas. Tarefa com migration também exige `db:reset`, `db:lint`, `test:db` e `db:types`.

Nenhuma tarefa mostra botão ou link para algo que ainda não funciona.

## T001 — Cria as tabelas e funções de produtos

- **Status:** Concluída
- **Objetivo:** Guardar produtos, materiais, categorias e histórico, com a proteção no banco.
- **Referências:** RF-010-13, RF-010-17, RN-010-01 a RN-010-05, RN-010-17 a RN-010-19, RN-010-24, RN-010-25, CA-010-03, CA-010-09, CA-010-10, CA-010-15 a CA-010-18, spec §3; plan §3.1 a §3.4, §3.6, D63 a D65
- **Dependências:** nenhuma
- **Arquivos:** `supabase/migrations/<timestamp>_create_products.sql`, `supabase/tests/13_products.test.sql`, `src/infrastructure/supabase/database.types.ts`, `docs/sdd/project/architecture.md`, `docs/sdd/index.md`
- **Conclusão:**
  - As cinco funções gravam tudo ou nada.
  - D63 a D68, P21 a P24 e a nota da P12 registradas; status da 010 alterado para `in_progress` no índice.
- **Testes:** pgTAP de cada constraint, inclusive grupo técnico e composição pela metade, e custo alterado com composição; SKU `abc-1` e `ABC-1`, e vários nulos; categoria repetida. `create_product` manual, com técnicos e cópia; `create_product_from_simulation` com cada coluna igual à origem, aprovando, já aprovada, versão antiga e inexistente; `update_product` ignorando custo e composição, e técnicos só no manual; `recalculate_product` com e sem preço; `set_product_cost`. `CF001`, `CF002` e material inválido desfazendo tudo. Histórico com motivo e autor, sem linha para custo igual, e gravação direta recusada. Material fora da gravação recusado. Excluir simulação e categoria mantém o produto; excluir impressora, tipo, rolo ou canal em uso é recusado. Cada operação permitida a usuário ativo e negada a `anon` e a conta desativada; `02_security_guard` passando.
- **Commit:** `feat(database): cria produtos, categorias e histórico de custos [T001]`
- **Evidência:**
  - Arquivos: `supabase/migrations/20261224200744_create_products.sql`, `supabase/tests/13_products.test.sql`, `database.types.ts`, `architecture.md`, `index.md`.
  - Red: `npm run test:db` falhou com `function public.create_product(jsonb, jsonb) does not exist`.
  - Green: `db:reset` sem erro; `test:db` com 13 arquivos e 608 testes, `PASS`; `db:lint` sem apontamentos; `db:types` gerado.
  - `lint`, `typecheck`, `format:check` e `test` sem falhas.
  - Desvio do plano §3.1: `unit_fees`, `unit_profit` e `net_margin_percent` entram na composição, porque o `CostingSnapshot` da §4 precisa deles e as taxas do produto podem mudar depois do cálculo. `suggested_price` faz parte do grupo: sem composição, fica nulo.
  - Desvio do plano §3.3: `create_product` aceita composição e `simulation_id`, para a cópia (T012). Duas funções auxiliares em `private` evitam repetir a gravação de materiais e a trava de versão.

## T002 — Cria o bucket de fotos

- **Status:** Concluída
- **Objetivo:** Guardar fotos acessíveis só a usuários ativos.
- **Referências:** RN-010-21, CA-010-07, CA-010-08, spec §3; plan §3.5, D66, D67, P22 a P24
- **Dependências:** T001
- **Arquivos:** `supabase/migrations/<timestamp>_create_product_photos.sql`, `supabase/tests/14_product_photos.test.sql`, `docs/sdd/project/architecture.md`
- **Conclusão:** P22, P23 e P24 resolvidas com `supabase-js` contra o banco local, ou trocadas pela alternativa do plano.
- **Testes:** pgTAP: bucket privado, com limite e formato; `select`, `insert` e `delete` permitidos a usuário ativo e negados a `anon` e a conta desativada; `update` negado; nome fora do padrão e outro bucket recusados.
- **Commit:** `feat(database): cria o bucket privado de fotos de produtos [T002]`
- **Evidência:**
  - Arquivos: `supabase/migrations/20261224201028_create_product_photos.sql`, `supabase/tests/14_product_photos.test.sql`, `tests/docker/authStub.ts` (o `db migrate` de teste precisa de um `storage` mínimo), `architecture.md`.
  - Red: 5 falhas em `14_product_photos` (bucket inexistente e envio recusado).
  - Green: `db:reset` sem erro; `test:db` com 14 arquivos e 626 testes, `PASS`; `db:lint` sem apontamentos; `db:types` sem mudança; `tests/docker/dbMigrate.test.ts` 6/6.
  - P22, P23 e P24 resolvidas com `supabase-js` contra o Supabase local, por script temporário.
  - `lint`, `typecheck`, `format:check` e `test` sem falhas.

## T003 — Extrai o retrato de custo das simulações

- **Status:** Concluída
- **Objetivo:** Permitir que produtos usem o retrato e a camada salva sem depender de uma simulação.
- **Referências:** RN-010-01, RNF-010-02; plan §4
- **Dependências:** nenhuma
- **Arquivos:** `src/features/simulations/domain/{entities,savedValues,snapshot}.ts` e testes
- **Conclusão:** Os testes de `simulations` passam sem mudar verificação.
- **Testes:** `toCosting` igual ao trecho correspondente de `toSnapshot`, com resultado novo e mantido, e `null` com pendência.
- **Commit:** `refactor(simulations): extrai o retrato de custo [T003]`
- **Evidência:**
  - Arquivos: `simulations/domain/{entities,savedValues,snapshot}.ts` e `snapshot.test.ts`.
  - Red: os 3 testes de `toCosting` falharam antes da função existir.
  - Green: 25 arquivos e 383 testes de `simulations` passando, sem mudar verificação existente.
  - `lint`, `typecheck`, `format:check` e `test` sem falhas.

## T004 — Calcula margem, taxas e recálculo

- **Status:** Concluída
- **Objetivo:** Ter todas as regras de valor do produto em funções puras.
- **Referências:** RF-010-14 a RF-010-16, RF-010-18, RN-010-06 a RN-010-16, CA-010-04, CA-010-11 a CA-010-13; plan §4
- **Dependências:** T001, T003
- **Arquivos:** `src/features/products/domain/{entities,estimate,channelFees,recalculate,productFrom}.ts` e testes
- **Conclusão:** Nenhuma fórmula é refeita, e o `domain/` não importa React, Supabase nem código de tela.
- **Testes:** Unitários de `estimate` por unidade, por pedido com e sem unidades, preço vazio e prejuízo; `feesChanged` com cada taxa e decimais escritos de outra forma; `planRecalculation`: cada item da RN-010-10 atualizado e cada um da RN-010-11 mantido, comissão ajustada, canal trocado com margem mantida e taxas novas, impressora e rolo arquivados com e sem substituto, primeiro recálculo de manual, parâmetro sem valor atual, tarifa ausente, nada alterado, canal que passou a cobrar por pedido, marcas de ajuste; valores iniciais de simulação e de cópia.
- **Commit:** `feat(products): calcula margem estimada e recálculo [T004]`
- **Evidência:**
  - Arquivos: `products/domain/{entities,estimate,channelFees,recalculate,productFrom}.ts` e testes; `src/testing/products/fixtures.ts`.
  - Red: os 4 arquivos de teste falharam sem os módulos.
  - Green: 4 arquivos e 46 testes de `products/domain` passando.
  - `lint`, `typecheck`, `format:check` e `test` sem falhas. O `domain/` não importa React, Supabase nem tela.
  - Correção na T001, em commit próprio: `recalculate_product` apagava `extra_costs_description`.
  - Detalhe do plano §4: marca de taxa só vale se o produto continua com o canal e o valor do cálculo; com canal escolhido depois, o recálculo usa as taxas atuais. `channelName`, taxas e embalagem são comparados com o salvo no produto. `unitsPerOrder` não informado continua vazio no que é gravado.

## T005 — Acessa produtos, categorias e fotos no Supabase

- **Status:** Concluída
- **Objetivo:** Repositórios tipados, com erros traduzidos.
- **Referências:** RF-010-05, RF-010-06, RF-010-12, RF-010-13, RN-010-04, RN-010-21, RN-010-25, CA-010-03, CA-010-16, RNF-010-02, RNF-010-03; plan §5, §6 e P21
- **Dependências:** T002, T004
- **Arquivos:** `src/features/products/{domain/*Repository.ts,data/*}`, `src/features/products/presentation/{productKeys,useProducts,useCategories,useProductPhoto}.ts`, `src/core/errors/errorMapper.ts`, `src/testing/products/*`, `docs/sdd/project/architecture.md` e testes
- **Conclusão:** P21 resolvida contra o banco local, ou trocada pela alternativa do plano.
- **Testes:** Mappers dos três grupos, com decimais exatos; com MSW, cada filtro sozinho e juntos, "Sem categoria", busca por nome e SKU com caracteres especiais, ordenação e página além do fim; cada gravação com sucesso, conflito, excluído, duplicado e item inexistente; histórico; originados; envio, download e remoção de foto e cada erro.
- **Commit:** `feat(products): acessa produtos, categorias e fotos [T005]`
- **Evidência:**
  - Arquivos: `products/domain/{entities,ProductRepository,CategoryRepository,PhotoRepository}.ts`, `products/data/*`, `products/presentation/{productKeys,useProducts,useCategories,useProductPhoto}.ts`, `core/errors/{AppError,errorMapper}.ts`, `src/testing/products/{fakeServer,msw}.ts`, `architecture.md`.
  - `simulations/data/simulationMapper.ts`: o mapeamento do retrato de custo foi extraído (`toCostingSnapshot`, `toCostingRow`, `toMaterialRows`) para produtos usarem, sem mudar verificação dos testes das simulações.
  - P21 resolvida contra o Supabase local, sem coluna `search_text`.
  - Red: os testes de `products/data` falharam sem os módulos. Green: 55 testes de dados passando.
  - `lint`, `typecheck`, `format:check` e `test` sem falhas.
  - Os ganchos de consulta ainda não têm teste próprio: são exercitados pelas telas da T006 em diante.

## T006 — Gerencia categorias

- **Status:** Concluída
- **Objetivo:** Criar, renomear e excluir categorias.
- **Referências:** RF-010-13, RN-010-24, CA-010-18, RNF-010-01; plan §7
- **Dependências:** T005
- **Arquivos:** `src/app/router.tsx`, `src/features/products/presentation/categories/*` e testes
- **Conclusão:** A rota funciona; a aba só aparece na T007, com a lista.
- **Testes:** Integração com MSW dos quatro estados; criar, renomear e nome repetido; excluir com e sem produtos, cancelar e falha; conflito; teclado e foco.
- **Commit:** `feat(products): gerencia categorias [T006]`
- **Evidência:**
  - Arquivos: `app/router.tsx`, `products/presentation/categories/{CategoryListPage,CategoryDialog}.tsx`, `schema.ts` e `CategoryListPage.test.tsx`; `src/testing/products/app.ts`.
  - Red: 16 testes falharam sem a rota. Green: 18 testes da tela passando.
  - `lint`, `typecheck`, `format:check` e `test` sem falhas.
  - A rota `/products/categories` funciona; `/products` segue "em construção" até a T007.

## T007 — Lista os produtos

- **Status:** Concluída
- **Objetivo:** Encontrar um produto por nome, SKU, categoria e situação.
- **Referências:** RF-010-05, RF-010-06, RN-010-06, RNF-010-01 a RNF-010-05; plan §6 e §7
- **Dependências:** T006
- **Arquivos:** `src/app/router.tsx`, `src/features/products/presentation/{ProductListPage,productColumns}.tsx`, `src/features/products/presentation/photo/ProductPhoto.tsx` e testes
- **Conclusão:** Busca, filtros, ordem e página sobrevivem a recarregar. Sem produtos, a tela não oferece "Novo produto" até a T009.
- **Testes:** Integração com MSW dos quatro estados; filtros no endereço e valor inválido ignorado; margem igual à do motor, inclusive prejuízo; miniatura carregando, ausente e com falha sem afetar a linha; cartões no celular; abas.
- **Commit:** `feat(products): lista os produtos [T007]`
- **Evidência:**
  - Arquivos: `app/router.tsx`, `app/routes.test.tsx` (Produtos deixa de estar "em construção"), `products/presentation/{ProductListPage,ProductsNav,productColumns,labels}.ts(x)`, `photo/ProductPhoto.tsx`, `ProductListPage.test.tsx`; `createdAt` no resumo da lista.
  - 15 testes da tela passando. Teste e código foram escritos no mesmo passo: a falha inicial (red) não foi executada; só o da miniatura chegou a falhar, antes da conversão por bytes.
  - `lint`, `typecheck`, `format:check` e `test` sem falhas.
  - Coluna "Criado em" acrescentada, para a ordenação por data do RF-010-05 ter onde ser escolhida. O nome vira link na T008.
  - Desvio do plano §7: a foto vira `data:` a partir dos bytes, sem `FileReader`, que não aceita o `Blob` do `fetch` no ambiente de teste.

## T008 — Mostra o detalhe do produto

- **Status:** Concluída
- **Objetivo:** Consultar dados, custo e histórico, mudar a situação e excluir.
- **Referências:** RF-010-07, RF-010-10, RF-010-11, RN-010-01, RN-010-02, RN-010-19, RNF-010-01; plan §5 a §7
- **Dependências:** T007
- **Arquivos:** `src/app/router.tsx`, `src/features/products/presentation/{ProductDetailPage,ProductActions}.tsx`, `src/features/products/presentation/cost/CostHistory.tsx` e testes
- **Conclusão:** O detalhe mostra só o que está salvo no produto, sem consultar cadastro.
- **Testes:** Integração com MSW: com composição, manual com e sem técnicos; origem presente e excluída; histórico vazio, com motivos, "Sistema" e várias páginas; foto com falha e nova tentativa; ativar e inativar; conflito; exclusão confirmada, cancelada, já excluída e com falha; os arquivos da foto só são apagados depois do produto, e falha neles não vira erro.
- **Commit:** `feat(products): mostra o detalhe, a situação e a exclusão [T008]`
- **Evidência:**
  - Arquivos: `app/router.tsx`, `app/routes.test.tsx` (`/products/123` deixa de ser página inexistente), `products/presentation/{ProductDetailPage,ProductDetails,ProductActions}.tsx`, `cost/CostHistory.tsx`, `photo/ProductPhoto.tsx`, `useProducts.ts`, `productColumns.tsx` (nome vira link) e testes.
  - `src/features/products` e `src/app`: 236 testes passando. Teste e código foram escritos no mesmo passo: a falha inicial (red) não foi executada.
  - `lint`, `typecheck`, `format:check` e `test` sem falhas.
  - A página do histórico fica no endereço (`costs`), como pede a constituição §3.

## T009 — Cadastra e edita produtos manuais

- **Status:** Concluída
- **Objetivo:** Criar e corrigir um produto vendo a margem antes de salvar.
- **Referências:** RF-010-04, RF-010-08, RF-010-18, RN-010-06 a RN-010-09, RN-010-18, RN-010-20, RN-010-25, CA-010-02, CA-010-03, CA-010-13, CA-010-16, RNF-010-01; plan §7 e §8
- **Dependências:** T008
- **Arquivos:** `src/app/router.tsx`, `src/features/products/presentation/{NewProductPage,EditProductPage}.tsx`, `src/features/products/presentation/form/*` e testes
- **Conclusão:** "Novo produto" e "Editar" aparecem e funcionam. A foto ainda não é editável.
- **Testes:** Unitários do schema por campo da spec §5. Integração com MSW: manual sem e com técnicos; tempos vazios como zero e reserva das configurações; margem ao digitar e prejuízo; troca de canal muda só as taxas; atualizar taxas; unidades por pedido; categoria criada na hora; SKU repetido no campo; técnicos bloqueados com composição; item arquivado já salvo mantido; refetch não troca o que está aberto; conflito, excluído, falha de rede e saída sem salvar.
- **Commit:** `feat(products): cadastra e edita produtos [T009]`
- **Evidência:**
  - Arquivos: `app/router.tsx`, `products/presentation/{NewProductPage,EditProductPage}.tsx`, `form/{ProductForm,CommercialFields,PriceFields,TechnicalFields}.tsx`, `form/{schema,values,toInput}.ts`, `ProductActions.tsx` ("Editar"), `ProductListPage.tsx` ("Novo produto"), `shared/ui/select-field.tsx` (movido das simulações), `testing/{products/app,simulations/sources}.ts` e testes.
  - Red: os testes do formulário falharam antes da implementação. Green: `src/features/products` com 195 testes passando.
  - `lint`, `typecheck`, `format:check` e `test` sem falhas.
  - Defeito achado pelos testes: função `input` criada dentro do componente recriava o campo a cada tecla e tirava o foco; as funções ficam fora do componente, como nos demais formulários.
  - "Atualizar taxas do canal" (RF-010-18) fica na edição.

## T010 — Envia, troca e remove a foto

- **Status:** Concluída
- **Objetivo:** Ter uma foto por produto sem risco de perdê-la em uma falha.
- **Referências:** RF-010-12, RN-010-21 a RN-010-23, CA-010-07, CA-010-14, RNF-010-01, RNF-010-05; plan §5 e §7
- **Dependências:** T009
- **Arquivos:** `src/features/products/domain/photoRules.ts`, `src/features/products/presentation/photo/{PhotoField,resizePhoto}.ts(x)`, `src/features/products/presentation/form/*` e testes
- **Conclusão:** Nenhuma falha apaga a foto anterior.
- **Testes:** Unitários de `checkPhoto` em 2 MB, um byte acima e cada formato. Integração com MSW, com a redução simulada: enviar, trocar, remover e desistir; ilegível; falha no primeiro e no segundo arquivo, na gravação e na remoção da antiga; resposta perdida não apaga nada; conflito; saída sem salvar; rótulo e teclado. A redução real é provada na T014.
- **Commit:** `feat(products): envia, troca e remove a foto [T010]`
- **Evidência:**
  - Arquivos: `products/domain/photoRules.ts`, `presentation/photo/{PhotoField.tsx,usePhotoSave.ts,resizePhoto.ts,toDataUrl.ts}`, `form/{ProductForm.tsx,values.ts,toInput.ts}`, `useProductPhoto.ts` e testes.
  - Red: os três arquivos de teste falharam sem os módulos. Green: `src/features/products` com 223 testes passando.
  - `lint`, `typecheck`, `format:check` e `test` sem falhas.
  - A redução real no navegador (`createImageBitmap` e `canvas`) fica para a T014; aqui ela é simulada.

## T011 — Cria produto a partir de simulação

- **Status:** Concluída
- **Objetivo:** Levar a simulação ao catálogo e mostrar o vínculo nos dois lados.
- **Referências:** RF-010-01 a RF-010-03, RF-010-19, RF-010-20, RN-010-02, RN-010-04, RN-010-05, CA-010-01, CA-010-09, CA-010-10; plan §1, §3.3, §7 e D68
- **Dependências:** T010
- **Arquivos:** `src/app/router.tsx`, `src/features/products/presentation/{NewProductPage.tsx,form/*,origin/*}`, `src/features/simulations/presentation/{SimulationDetailPage,SimulationActions}.tsx` e testes
- **Conclusão:** Nenhum arquivo de `simulations` importa `products`.
- **Testes:** Integração com MSW: aprovada e em análise; desistir não envia nada; aviso de já originados; simulação alterada, excluída, inexistente e identificador inválido; `simulation` vence `from`; originados com lista, vazio e erro; aviso de exclusão com zero, um, vários e contagem indisponível.
- **Commit:** `feat(products): cria produto a partir de simulação [T011]`
- **Evidência:**
  - Arquivos: `app/router.tsx`, `products/presentation/{NewProductPage.tsx,origin/*,form/*,ProductDetails.tsx}`, `simulations/presentation/{SimulationDetailPage,SimulationActions}.tsx`, `shared/ui/confirm-dialog.tsx` (descrição aceita elementos), `testing/simulations/app.ts` e testes.
  - Red: 16 dos 18 testes falharam antes da implementação. Green: produtos, telas de simulações e rotas com 510 testes passando.
  - `lint`, `typecheck`, `format:check` e `test` sem falhas; nenhum arquivo de `simulations` importa `products`.
  - Desvio do plano §6: excluir a simulação não invalida `['products']` (`simulations` não pode conhecer as chaves de produtos, e o detalhe e os originados já são relidos ao abrir, com `staleTime` 0).

## T012 — Duplica um produto

- **Status:** Concluída
- **Objetivo:** Partir de um produto sem alterá-lo.
- **Referências:** RF-010-09, CA-010-19; plan §5
- **Dependências:** T011
- **Arquivos:** `src/features/products/presentation/{NewProductPage,ProductActions}.tsx`, `src/features/products/presentation/form/*` e testes
- **Conclusão:** "Duplicar" aparece no detalhe, e nada é gravado até salvar.
- **Testes:** Integração com MSW: nome no limite de 150, SKU em branco, composição idêntica e origem mantida; manual; foto enviada com novo identificador, removida na cópia e com falha ao baixar a original; original inalterado; inexistente.
- **Commit:** `feat(products): duplica um produto [T012]`
- **Evidência:**
  - Arquivos: `products/presentation/{NewProductPage.tsx,ProductActions.tsx,CopyProduct.test.tsx}`, `form/{ProductForm,PriceFields,toInput}.ts(x)`, `photo/usePhotoSave.ts`.
  - Red: os 9 testes falharam antes da implementação. Green: `src/features/products` com 250 testes passando.
  - `lint`, `typecheck`, `format:check` e `test` sem falhas.
  - Na cópia de um produto manual, o custo pode ser digitado; com composição, fica só para leitura.

## T013 — Recalcula e informa o custo

- **Status:** Concluída
- **Objetivo:** Atualizar o custo só com confirmação e com registro.
- **Referências:** RF-010-14 a RF-010-17, RN-010-10 a RN-010-19, CA-010-04, CA-010-05, CA-010-11, CA-010-12, CA-010-15, RNF-010-01; plan §4 e §7
- **Dependências:** T008, T009
- **Arquivos:** `src/features/products/presentation/cost/{RecalculateDialog,SetCostDialog}.tsx`, `src/features/products/presentation/ProductActions.tsx`, `src/features/simulations/presentation/form/{SubstituteFields,ChangeTable}.tsx` (só o necessário para o reuso) e testes
- **Conclusão:** O valor gravado é o mostrado antes de confirmar.
- **Testes:** Integração com MSW: antes e depois; cancelar não envia; preço aplicado e não aplicado; sem diferença; substitutos; parâmetro mantido; pendência impede confirmar; fontes mudam com o diálogo aberto; primeiro recálculo de manual; sem técnicos, só informar custo; informar com composição pede confirmação e libera os técnicos; histórico atualizado; conflito e falha de rede; teclado, foco e celular.
- **Commit:** `feat(products): recalcula e informa o custo [T013]`
- **Evidência:**
  - Arquivos: `products/presentation/cost/{RecalculateDialog,SetCostDialog,writeFailure}.tsx`, `ProductActions.tsx`, `domain/recalculate.ts` (devolve o que falta para a tela explicar), `simulations/presentation/form/SubstituteFields.tsx` (só o tipo das linhas) e `Recalculate.test.tsx`.
  - Red: os 17 testes falharam antes da implementação. Green: produtos e simulações com 650 testes passando.
  - `lint`, `typecheck`, `format:check` e `test` sem falhas.

## T014 — Valida os fluxos no navegador

- **Status:** Concluída
- **Objetivo:** Provar os fluxos completos em navegador real.
- **Referências:** CA-010-01, CA-010-02, CA-010-04, CA-010-05, CA-010-07, CA-010-14, CA-010-19, RN-010-22, RNF-010-01, RNF-010-04; plan §9
- **Dependências:** T012, T013
- **Arquivos:** `tests/e2e/products.spec.ts`, `tests/e2e/fakeSupabase.ts`, `src/testing/products/*`
- **Conclusão:** `test:e2e` sem falhas e sem teste ignorado.
- **Testes:** Simulação em análise até o produto e o recálculo; manual; duplicar e excluir; categorias. Fotos reais em JPG, PNG transparente e WebP: dimensões, formato, orientação e tamanho enviados; arquivo ilegível. Fluxos só pelo teclado e em 360 px sem rolagem lateral.
- **Commit:** `test(products): valida o catálogo no navegador [T014]`
- **Evidência:**
  - Arquivos: `tests/e2e/products.spec.ts`, `tests/e2e/fakeSupabase.ts` (produtos e bucket em memória).
  - `test:e2e`: 55 passed (1.5m), sem falhas nem ignorados; 9 são dos produtos. São testes de verificação: passaram na primeira execução, sem etapa red.
  - Fotos reais em JPG, PNG transparente e WebP conferidas nos bytes enviados: 1200×900 e 160×120, fundo branco e orientação da câmera respeitada.
  - `lint`, `typecheck`, `format:check` e `test` sem falhas.

## T015 — Valida na imagem e documenta

- **Status:** Concluída
- **Objetivo:** Provar valores e acesso no banco real e registrar o uso.
- **Referências:** CA-010-01, CA-010-04, CA-010-05, CA-010-08, CA-010-09, CA-010-11, CA-010-13, CA-010-16 a CA-010-18, RN-010-01, RNF-010-05; plan §9 e §11
- **Dependências:** T014
- **Arquivos:** `tests/docker/products.test.ts`, `README.md`, `docs/sdd/constitution.md`, `docs/sdd/project/architecture.md`, `docs/sdd/index.md`
- **Conclusão:**
  - `build`, `test:e2e` e `test:docker` sem falhas.
  - O README explica a área, avisa que a imagem nova exige `db migrate` e atualiza a seção de cópia das fotos, que hoje diz não haver nenhuma.
  - A constituição recebe só regras permanentes novas: fotos, histórico por trigger e sentido da dependência.
  - Status da 010 alterado para `in_validation` no índice.
- **Testes:** Com Supabase local: custo idêntico ao da simulação; mudar rolo, kWh, reserva e taxas mantém o produto, e o recálculo atualiza só o previsto; excluir simulação e categoria; edição concorrente; endereço da foto sem login, com conta ativa e desativada; envio acima do limite direto ao bucket; CSP sem violação ao mostrar e trocar a foto.
- **Commit:** `test(products): valida o catálogo na imagem e documenta a área [T015]`
- **Evidência:**
  - Arquivos: `tests/docker/{products,simulations}.test.ts`, `README.md`, `docs/sdd/{constitution,project/architecture,index}.md`, `spec.md` (status).
  - Com Supabase local recriado: `build` sem falhas; `test:docker` com 11 arquivos e 78 testes passando, 10 deles dos produtos. `test:e2e` com 55 passando (T014, sem mudança de código depois).
  - Na primeira execução completa, 2 testes de simulações falharam: o detalhe agora tem a seção "Produtos originados", que carrega depois, e a comparação de texto a pegava pela metade. O teste passou a esperar a seção; nenhuma verificação mudou.
  - Os testes dos produtos na imagem são de verificação: passaram na primeira execução, sem etapa red.
  - `lint`, `typecheck`, `format:check` e `test` sem falhas.
  - Não feito: nada foi conferido em projeto Supabase hospedado.

## Ajuste posterior

Os nomes de 11 testes citavam o critério errado (por exemplo, o de SKU repetido citava o CA-010-13). Só os nomes mudaram.

## Cobertura

| Requisitos | Tarefas |
| --- | --- |
| RF-010-01 a RF-010-03 | T001, T011, T014 |
| RF-010-04, RF-010-08, RF-010-18 | T004, T009, T014 |
| RF-010-05, RF-010-06 | T005, T007 |
| RF-010-07, RF-010-10, RF-010-11 | T008 |
| RF-010-09 | T012, T014 |
| RF-010-12 | T002, T005, T010, T014 |
| RF-010-13 | T001, T005, T006 |
| RF-010-14 a RF-010-17 | T001, T004, T013 |
| RF-010-19, RF-010-20 | T011 |
| RN-010-01 a RN-010-05 | T001, T003, T005, T008, T011, T015 |
| RN-010-06 a RN-010-09 | T004, T007, T009 |
| RN-010-10 a RN-010-16 | T004, T013 |
| RN-010-17 a RN-010-20 | T001, T008, T009, T013 |
| RN-010-21 a RN-010-23 | T002, T005, T010, T014, T015 |
| RN-010-24, RN-010-25 | T001, T005, T006, T009 |
| RNF-010-01 a RNF-010-05 | T003 a T010, T013 a T015 |
| CA-010-01, CA-010-09, CA-010-10 | T001, T011, T014, T015 |
| CA-010-02, CA-010-03, CA-010-13 | T001, T004, T005, T009, T014, T015 |
| CA-010-04, CA-010-05, CA-010-11, CA-010-12, CA-010-15 | T001, T004, T013 a T015 |
| CA-010-06 | Transferido para a 011 |
| CA-010-07, CA-010-08, CA-010-14 | T002, T010, T014, T015 |
| CA-010-16 a CA-010-18 | T001, T005, T006, T009, T015 |
| CA-010-19 | T012, T014 |
