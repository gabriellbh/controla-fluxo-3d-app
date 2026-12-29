# 010 — Tarefas

[Spec](spec.md) · [Plano](plan.md) · Branch `feat/010-products` · Um commit por tarefa

Situações: *Pendente*, *Em andamento*, *Bloqueada*, *Concluída*. Ao concluir, registrar arquivos, comandos e resultados reais abaixo da tarefa.

**Branch de origem:** `main`, depois que a 009 entrar nela, decidido pelo usuário em 28/12/2026.

**Só começa** com a 009 concluída. A T001 não depende dela e pode ser adiantada.

**Desvio de 29/12/2026:** o usuário pediu para executar a 010 em seguida à 009, que está em `in_validation`. A branch saiu de `feat/009-simulation-history`. Entra em `main` só depois da 008 e da 009.

## T001 — Protótipo da foto (PM9)
**Situação:** Bloqueada · **Depende de:** — · **Cobre:** RF-M010-08, 09 (risco) · **Plano:** §4, §7
- Tela descartável, em aparelho real nos dois sistemas. Precisa do usuário para fotografar em HEIC.
- **Pronto quando:** tempo, memória, orientação, metadados e permissão estão registrados por aparelho; os pacotes estão fixados; e PM9 está resolvida em `architecture.md`.
- **Commit:** `build(products): define pacotes de foto [T001]`
- **Bloqueio (29/12/2026):** não há aparelho conectado, e a tarefa precisa de uma foto em HEIC tirada pelo usuário. PM9 continua aberta.
- **Desvio (29/12/2026):** o usuário pediu para finalizar a implementação, e os pacotes de §8.1 (`image_picker` 1.2.4 e `image` 4.15.1) foram fixados na T011, sem o protótipo.
- **Decisão do usuário (29/12/2026):** testar em aparelho somente no Android. A conferência no iOS fica **não verificada**.

## T002 — Domínio
**Situação:** Concluída · **Depende de:** — · **Cobre:** RN-010-06 a 16, RN-M010-01, CA-M010-08, 10 · **Plano:** §2
- **Pronto quando:** os casos do web passam, o mínimo tem teste próprio e os testes de `simulations` continuam verdes, sem mudança de verificação.
- **Commit:** `feat(products): cria domínio de produtos [T002]`
- **Resultado (29/12/2026):** `tool/check.sh` verde. Casos do web de `estimate`, `channelFees`, `recalculate` e `productFrom` com os mesmos valores, e o preço mínimo com teste próprio. `savedValuesOf` e `toCosting` já estavam como o plano pede.
- **Arquivos:** `lib/features/products/domain/{product,estimate,channel_fees,product_from,recalculate}.dart`, `lib/features/simulations/domain/simulation.dart` (`withMargin`, `adjusts`, `withSaleInfo`), `test/features/products/{product_fixtures,product_domain_test,recalculate_test}.dart`.

## T003 — Dados
**Situação:** Concluída · **Depende de:** T002 · **Cobre:** CA-M010-01, 04, 13 · **Plano:** §3
- **Pronto quando:** o contrato cobre cada linha da §3 do plano, a busca com caracteres especiais e o custo igual ao da simulação.
- **Commit:** `feat(products): grava e lê produtos [T003]`
- **Resultado (29/12/2026):** `tool/check.sh` verde; contrato de produtos no Supabase local com 6 testes verdes (cinco funções, busca com vírgula, parênteses, aspas, `%` e `_`, custo igual ao da simulação, produto com venda, SKU, conflito, histórico e categorias). Os códigos do Storage (PM5) ficam na T010.
- **Arquivos:** `lib/features/products/domain/{product,product_repository,category,category_repository}.dart`, `lib/features/products/data/*`, `test/features/products/product_dto_test.dart`, `test/contract/product_contract_test.dart`.

## T004 — Lista e aba
**Situação:** Concluída · **Depende de:** T003 · **Cobre:** RF-M010-01 · **Plano:** §5
- Sem foto ainda: ícone neutro.
- **Pronto quando:** busca, filtros, ordem e estados têm teste, e a barra mostra Simulações, Produtos e Mais.
- **Commit:** `feat(products): lista produtos [T004]`
- **Resultado (29/12/2026):** `tool/check.sh` verde. Lista com busca, filtros, ordem, vazio, falha e 360 px com fonte em 200%; Produtos é a segunda aba. A linha ainda não abre o detalhe (T005) e não há ação de criar (T006). Sem conferência em aparelho.
- **Arquivos:** `lib/features/products/presentation/{products_area,list/*,photo/product_thumbnail}.dart`, `lib/app/{areas,start,injection,injection.config}.dart`, `lib/app/theme/{app_icons,app_dimens}.dart`, `test/features/products/{products_fakes,products_app,product_list_test}.dart`.

## T005 — Detalhe e ações
**Situação:** Concluída · **Depende de:** T004 · **Cobre:** RF-M010-02, 03, 05, RN-M010-07, CA-M010-13 · **Plano:** §5
- **Pronto quando:** os testes cobrem produto com e sem composição, prejuízo, histórico, inativar, exclusão recusada com inativação e regras mais novas.
- **Commit:** `feat(products): cria detalhe do produto [T005]`
- **Resultado (29/12/2026):** `tool/check.sh` verde. Detalhe com e sem composição, prejuízo, histórico, inativar, exclusão recusada com inativação, conflito, regras mais novas e 360 px com fonte em 200%. Sem conferência em aparelho.
- **Diferenças:** o menu ainda não tem "Recalcular custo" nem "Informar custo" (T009), e "Editar" e "Duplicar" chegam na T006, junto com o bloqueio por regras mais novas. O preço de lista do design com "—" não ocorre.
- **Arquivos:** `lib/features/products/presentation/{detail/*,products_area,list/product_list_page,photo/product_thumbnail}.dart`, `lib/app/theme/app_dimens.dart`, `test/features/products/{products_fakes,product_detail_test}.dart`.

- **Correção (29/12/2026):** a exclusão agora apaga os arquivos da foto, como o web e como a confirmação promete. Teste de widget e de contrato.

## T006 — Formulário manual, edição e cópia
**Situação:** Concluída · **Depende de:** T005 · **Cobre:** RF-M010-04, 05, 10, RN-M010-08, CA-M010-04, 10, 14 · **Plano:** §5
- **Pronto quando:** dados técnicos opcionais, troca de canal, taxas alteradas, SKU repetido, conflito, prejuízo e saída têm teste.
- **Commit:** `feat(products): cadastra e edita produto [T006]`
- **Resultado (29/12/2026):** `tool/check.sh` verde, 1.263 testes. Cadastro manual, edição e cópia, com dados técnicos opcionais, troca de canal, taxas alteradas, SKU repetido, conflito, prejuízo, falha, saída e regras mais novas. Sem conferência em aparelho.
- **Diferenças:** a foto chega na T011 e criar categoria dentro do cadastro, na T007. Na criação, o campo de custo é digitado; o texto "Da simulação" aparece sem a data.
- **Arquivos:** `lib/features/products/presentation/{form/*,products_area,list/product_list_page,detail/product_detail_page}.dart`, `lib/features/simulations/presentation/update_required.dart` (texto configurável), `lib/app/start.dart`, `test/features/products/{products_fakes,products_app,product_form_test}.dart`.

## T007 — Categorias
**Situação:** Concluída · **Depende de:** T006 · **Cobre:** RF-M010-07 · **Plano:** §3, §5
- **Pronto quando:** criar dentro do cadastro já a escolhe, nome repetido aparece no campo e excluir em uso informa a contagem.
- **Commit:** `feat(products): gerencia categorias [T007]`
- **Resultado (29/12/2026):** `tool/check.sh` verde, 1.270 testes. Criar dentro do cadastro já escolhe, nome repetido aparece no campo, excluir em uso informa a contagem, e a tela abre pelos filtros e pela escolha de categoria. Sem conferência em aparelho.
- **Arquivos:** `lib/features/products/presentation/{categories/*,products_area,form/product_form_page,list/product_filter_sheet,list/product_list_page}.dart`, `test/features/products/{category_test,products_fakes,products_app}.dart`.

## T008 — Produto a partir de simulação
**Situação:** Concluída · **Depende de:** T006 · **Cobre:** RF-M010-04, 11, RN-M010-09, CA-M010-01, 09 · **Plano:** §1, §5
- **Pronto quando:** criar, aprovar e criar, desistir, simulação alterada, já usada e aviso de exclusão têm teste, e `simulations` não importa `products`.
- **Commit:** `feat(products): cria produto da simulação [T008]`
- **Resultado (29/12/2026):** `tool/check.sh` verde, 1.279 testes. Criar, aprovar e criar, desistir, simulação alterada, já usada e aviso de exclusão têm teste; um teste de arquitetura confere que nenhuma outra feature importa `products` (DA13). O "custo idêntico ao web" (CA-M010-01) foi conferido só pelo fake: o banco copia o retrato, e a conferência lado a lado com o web não foi feita.
- **Diferenças:** nas telas de criação por simulação, o custo aparece sem os dados técnicos (ficam no detalhe do produto); o link para um produto já criado sai do formulário, e pergunta antes se houver algo digitado.
- **Arquivos:** `lib/app/{origin_slots,areas,start}.dart`, `lib/features/products/presentation/{origin/*,form/product_form_page,products_area}.dart`, `lib/features/simulations/presentation/{simulations_area,detail/simulation_detail_page}.dart`, `lib/shared/forms/record_form_scaffold.dart` (texto de conflito), testes de `products` e `test/architecture/no_double_test.dart`.

## T009 — Recalcular e informar custo
**Situação:** Concluída · **Depende de:** T005 · **Cobre:** RF-M010-06, CA-M010-05, 08, 11 · **Plano:** §2, §5
- **Pronto quando:** substituto, sem valor atual, pendência, sem diferença, opção de preço, primeira vez e descarte da composição têm teste.
- **Commit:** `feat(products): recalcula e informa custo [T009]`
- **Resultado (29/12/2026):** `tool/check.sh` verde, 1.291 testes; contrato de produtos 6 verdes no Supabase local, agora conferindo que informar o custo descarta a composição, mantém os dados técnicos e registra o anterior (CA-M010-11). Substituto, sem valor atual, pendência com atalho, sem diferença, opção de preço e primeira vez têm teste.
- **Diferenças:** recalcular e informar custo são telas próprias (`/products/:id/recalculate` e `/cost`); o texto "rolo a R$ …/g e energia a …" do desenho deu lugar à lista do que mudou; o desenho não tem o sugerido nem a margem, incluídos pela spec.
- **Arquivos:** `lib/features/products/presentation/{cost/*,products_area,detail/product_detail_page}.dart`, `lib/features/simulations/presentation/update/{update_page,change_row,substitute_fields}.dart`, `test/features/products/{product_cost_test,products_app,products_fakes,product_fixtures}.dart`, `test/contract/product_contract_test.dart`.

## T010 — Exibição das fotos
**Situação:** Concluída · **Depende de:** T005 · **Cobre:** RN-M010-04, CA-M010-07, 15 · **Plano:** §3, §4
- Inclui o contrato dos códigos do Storage (PM5).
- **Pronto quando:** cache, limite, falha de uma foto e limpeza ao sair têm teste, e PM5 está resolvida em `architecture.md`.
- **Commit:** `feat(products): exibe fotos [T010]`
- **Resultado (29/12/2026):** `tool/check.sh` verde, 1.297 testes; contrato do Storage 5 verdes no Supabase local. Cache com limite de 30 MB, um pedido por foto, falha não guardada, falha de uma foto na lista e limpeza ao sair têm teste; PM5 resolvida em `architecture.md`. CA-M010-07 (rolar 200 produtos com foto em aparelho) **não verificado**; o CA-M010-15 foi conferido só por teste (memória).
- **Arquivos:** `lib/features/products/{domain/photo,domain/photo_cache,data/photo_repository_impl,presentation/photo/product_thumbnail}.dart`, `lib/app/{photo_cleanup,start,injection,injection.config}.dart`, `lib/infrastructure/supabase/supabase_errors.dart`, `test/features/products/{photo_test,products_app,products_fakes}.dart`, `test/contract/photo_contract_test.dart`.

## T011 — Foto no cadastro
**Situação:** Concluída · **Depende de:** T001, T006, T010 · **Cobre:** RF-M010-08, 09, RN-M010-02, 03, 05, 06, CA-M010-03, 06, 12, 15 · **Plano:** §4
- **Pronto quando:** cada linha da tabela de falhas tem teste, o JPG não tem metadados, o arquivo temporário é apagado, a cópia envia arquivo próprio e o recorte funciona sem gesto.
- **Commit:** `feat(products): adiciona foto ao produto [T011]`
- **Resultado (29/12/2026):** `tool/check.sh` verde, 1.325 testes; contrato no Supabase local, 74 verdes, com o envio das duas imagens. `flutter build apk --debug` compilou. Cada falha de envio e gravação, o JPG sem metadados (com orientação e localização na origem), o temporário apagado, a cópia com arquivo próprio, o recorte por botões, a câmera negada e 360 px com fonte em 200% têm teste. **Sem conferência em aparelho.**
- **Diferenças:** "Recortar" é um botão ao lado de "Trocar foto", que o design não desenha; a moldura vazia não é tracejada. A regra de arquitetura passou a aceitar `double` e a cor do fundo do JPG em `infrastructure/images/`, e `double` em `presentation/photo/`. O detalhe ganhou "Tentar novamente" quando a foto não carrega, que faltava na T010.
- **Arquivos:** `lib/features/products/{domain/{photo,save_product},data/photo_repository_impl,presentation/{photo/{photo_field,crop_page,product_thumbnail},form/{product_form_page,product_values},products_area}}.dart`, `lib/infrastructure/images/*`, `lib/app/{injection,injection.config,start}.dart`, `lib/app/theme/app_icons.dart`, `lib/core/errors/app_error.dart`, `lib/shared/forms/record_form_scaffold.dart`, `ios/Runner/{Info,Info-dev}.plist`, `pubspec.{yaml,lock}`, testes.

## T012 — Validação
**Situação:** Em andamento · **Depende de:** T001 a T011 · **Cobre:** todos os critérios
- `tool/check.sh`, `flutter test --tags contract` no Supabase **local** e `graphify update .`.
- Em aparelho, com o web no mesmo banco: CA-M010-01, 02, 03, 06, 07, 13, 14, 15 e 16.
- **Pronto quando:** cada critério tem evidência com data e aparelho ou está como **não verificado**, e o índice está em `in_validation`.
- **Commit:** `docs(sdd): registra validação da 010 [T012]`

### Validação parcial de 29/12/2026

Nenhum aparelho conectado. `tool/check.sh` verde (formatação, análise sem problemas, 1.325 testes); `flutter test --tags contract` no Supabase **local**, 74 verdes; APK de depuração compilado; `graphify update .` feito. O usuário decidiu testar somente em Android físico; a sonda no simulador iOS foi cancelada a pedido dele, sem resultado.

| Critério | Situação | Evidência (29/12/2026, sem aparelho) |
| --- | --- | --- |
| CA-M010-01 | Parcial | contrato e testes de domínio, DTO e tela: o custo da simulação é copiado. Comparação lado a lado com o web **não feita** |
| CA-M010-02 | **Não verificado** | orientação e ausência de metadados por `ui_photo_codec_test`, com JPG; HEIC em aparelho e a foto no web não |
| CA-M010-03 | Verificado por teste | `save_product_test`, `product_photo_form_test`; queda de rede real não |
| CA-M010-04 | Verificado por teste | `product_contract_test`, `product_form_test` |
| CA-M010-05 | Verificado por teste | `recalculate_test`, `product_cost_test` |
| CA-M010-06 | Parcial | `product_photo_form_test`, com a câmera negada simulada |
| CA-M010-07 | **Não verificado** | precisa de aparelho e das 200 fotos |
| CA-M010-08 | Verificado por teste | `recalculate_test`, com os valores do web |
| CA-M010-09 | Verificado por teste | `product_from_simulation_test` |
| CA-M010-10 | Verificado por teste | `product_form_test` |
| CA-M010-11 | Verificado por teste | `product_contract_test`, `product_cost_test` |
| CA-M010-12 | Verificado por teste | `save_product_test`, `product_photo_form_test` |
| CA-M010-13 | Parcial | `product_contract_test`, `product_detail_test`; venda feita no web não conferida no aparelho |
| CA-M010-14 | Parcial | versão antiga gera conflito (contrato e tela); os dois sistemas lado a lado não |
| CA-M010-15 | Parcial | `photo_test` (memória) e `device_photo_source_test` (temporário); armazenamento do aparelho não conferido |
| CA-M010-16 | Parcial | 360 px com fonte em 200% por teste; sem TalkBack |

## Cobertura

| Requisito | Tarefas |
| --- | --- |
| RF-M010-01 | T003, T004 |
| RF-M010-02, 03, 05 | T005, T006 |
| RF-M010-04 | T006, T008 |
| RF-M010-06 | T009 |
| RF-M010-07 | T007 |
| RF-M010-08, 09 | T001, T011 |
| RF-M010-10 | T006 |
| RF-M010-11 | T008 |
| CA-M010-02, 16 | T001, T011, T012 |
