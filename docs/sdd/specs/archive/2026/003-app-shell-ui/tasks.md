# 003 — Tarefas

**Status:** `completed` · **Arquivada em:** 28/12/2026

[Spec](spec.md) · [Plano](plan.md) · Branch `feat/003-app-shell-ui` · Um commit por tarefa

Situações: *Pendente*, *Em andamento*, *Bloqueada*, *Concluída*. Ao concluir, registrar arquivos, comandos e resultados reais abaixo da tarefa.

## T001 — Tema e componentes do design
**Situação:** Concluída (28/12/2026) · **Depende de:** 002 · **Cobre:** RF-M003-07, RF-M003-08 · **Plano:** §2
- Copiar tema, componentes e galeria, com os ajustes da tabela, menos os campos.
- **Pronto quando:** a análise não acusa nada, um teste reprova cor ou tamanho escrito fora do tema, e os valores conferem com `tokens.json`.

**Registro**
- Arquivos: `lib/app/theme/`, `lib/app/gallery/`, `lib/shared/components/`, `lib/app/app.dart` (tema aplicado), `pubspec.yaml` (`lucide_icons_flutter`), `test/architecture/`, `test/app/theme/tokens_test.dart`, `test/shared/components/`.
- `tool/check.sh`: 350 testes verdes, análise sem avisos.
- Alcance do teste de estilo: cor é recusada fora de `app/theme/`; tamanho, fora de `app/theme/`, `app/gallery/` e `shared/components/`, onde as medidas são a geometria do design.
- Temporário: `pendingStyle`, em `test/architecture/rules.dart`, lista as oito telas da 001 e da 002 com medidas escritas. A T005 e a T010 a esvaziam.
- Branch criada a partir de `feat/002-auth`, e não de `develop`, que está no commit inicial.

## T002 — Componentes novos e galeria
**Situação:** Concluída (28/12/2026) · **Depende de:** T001 · **Cobre:** RF-M003-09, RNF-M003-01, CA-M003-07 · **Plano:** §2
- **Pronto quando:** todos os componentes estão na galeria; ela passa em 360 px, com fonte em 100% e 200%, sem estouro; e o pacote de produção não contém a rota.

**Registro**
- Arquivos: `cf_tab_header.dart`, `cf_duration_field.dart` (novos); `CfFilterButton`, `CfAction`/`showCfActionSheet`, `showCfConfirm`, `CfDateField`, `CfFieldError` nos arquivos existentes; galeria; `lib/app/dev_tools.dart` e rota `/dev/gallery`.
- Adiantado da tabela da §2, porque os componentes novos precisam: erro e limpar no `CfSelectField`; tipo de teclado, formatadores e rótulo falado no `CfField`.
- Defeitos do código do design achados pelos testes e corrigidos: botão do `CfSummaryBar` sem rótulo para o leitor de tela; campo do `CfStepper` com 30 px de toque.
- `tool/check.sh` verde: galeria em 360 px com fonte em 100% e 200%, toque, rótulos e contraste.
- Pacote de produção: APKs de release arm64 de `prod` e `dev`; textos que só existem na galeria aparecem no `libapp.so` de `dev` e não no de `prod`. No iOS, não verificado.

## T003 — Formatos
**Situação:** Concluída (28/12/2026) · **Depende de:** 001 · **Cobre:** CA-M003-08, RF-003-07 · **Plano:** §4
- **Pronto quando:** todos os vetores do web passam com o aparelho em pt-BR e em inglês, e há teste para o texto falado.

**Registro**
- Arquivos: `lib/shared/format/formats.dart`, `spoken.dart`, `lib/core/sao_paulo.dart`, `test/fixtures/web_formats.json`, `test/shared/format/formats_test.dart`.
- Vetores: entradas de `format.test.ts` do web e saídas geradas pelo `format.ts` dele no Node, com o espaço não separável.
- `tool/check.sh` verde: todos os vetores com o aparelho em pt-BR e em inglês, e o texto falado.
- São Paulo com deslocamento fixo de −3 h: não há horário de verão desde 2019. Se voltar, muda só `sao_paulo.dart`.

## T004 — Campos
**Situação:** Concluída (28/12/2026) · **Depende de:** T002, T003 · **Cobre:** RF-M003-15 a 18, RF-M003-22, CA-M003-02 · **Plano:** §5
- **Pronto quando:** os testes cobrem ponto digitado, ponto em campo inteiro, as três colagens da spec, cada mensagem, seleção ao entrar, duração com parte vazia e data limpa.

**Registro**
- Arquivos: `lib/shared/fields/` (formatador, controller, `DecimalField`, `DateField`, `field_rules.dart`), `cf_field.dart`, `formats.dart`, `sao_paulo.dart`, `lib/app/localization.dart`, `app.dart`, `test/shared/fields/`.
- Duração: o `CfDurationField` já recebe os dois textos; `durationTexts` e `readDuration` convertem. Sem widget a mais.
- Mensagens que a spec não traz (obrigatório, inteiro, máximo, tamanho e datas): as do web.
- Pacote: só `flutter_localizations`. O `intl` previsto na §1 do plano vem com ele e não é importado.
- **Decisão nova, a conferir no aparelho:** o teclado numérico do iOS não tem tecla de avançar; o campo em foco ganha um botão "Avançar" (ou "Concluir"), só no iOS (RF-M003-17).
- `tool/check.sh` verde, inclusive as três colagens, o ponto digitado e o aparelho em inglês.

## T005 — Casca, abas e "Mais"
**Situação:** Concluída (28/12/2026) · **Depende de:** T002 · **Cobre:** RF-M003-01, 02, 05, 06, CA-M003-01 · **Plano:** §3
- **Pronto quando:** com áreas falsas, os testes provam ordem, pilha e rolagem por aba, toque na aba atual, barra ausente com uma aba e telas de endereço desconhecido.

**Registro**
- Arquivos: `lib/app/` (`areas.dart`, `area_routes.dart`, `per_account.dart`, `shell/app_shell.dart`, `not_found_page.dart`, `more/more_page.dart`, `router.dart`, `start.dart`), `lib/core/records.dart`, `lib/shared/forms/missing_record.dart`, `cf_list_row.dart` (`danger`), `app_icons.dart`, `test/app/shell/`.
- Área nova: entra em `appAreas`; sub-rotas com `pageRoute`, `recordRoute` e `formRoute`, que já isolam por conta (RN-M002-03).
- A galeria virou área de "Mais", só no desenvolvimento. `appAreas` de produção está vazia.
- Formulário abre como `MaterialPage` em tela cheia, com a transição do sistema (token `motion.screen`).
- `more_page.dart` saiu de `pendingStyle`.
- `tool/check.sh` verde: 432 testes, com as oito áreas falsas.

## T006 — Base de lista
**Situação:** Concluída (28/12/2026) · **Depende de:** T002 · **Cobre:** RF-M003-10 a 14, RN-M003-01, RNF-M003-03 · **Plano:** §6
- `RecordChanges`, `PagedListCubit`, `PagedListView` e folha de filtros.
- **Pronto quando:** há teste para cada situação da §5 da spec, resposta fora de ordem, repetido e rolagem mantida ao voltar do detalhe.

**Registro**
- Arquivos: `lib/shared/lists/` (`paged_list_cubit.dart`, `paged_list_view.dart`, `list_search_field.dart`, `filter_sheet.dart`), `lib/core/records.dart` (`RecordChanges`), `page.dart` (`fetchPage` aceita `size`), `test/shared/lists/`.
- Contrato para as features: o carregador recebe `(page, size, search, filters)`; a releitura em segundo plano pede a página 1 com o tamanho já carregado. Os filtros implementam `ListFilters`.
- `RecordChanges` ainda não está na injeção: a 005 registra, junto do primeiro repositório que publica.
- Leitor de tela: cada linha tem a ação "Atualizar"; sem linhas, há um botão que só o leitor encontra.
- `tool/check.sh` verde: cada situação da §5, resposta fora de ordem, repetido e rolagem ao voltar do detalhe.

## T007 — Base de formulário e detalhe
**Situação:** Concluída (28/12/2026) · **Depende de:** T004, T005 · **Cobre:** RF-M003-03, 04, 21, RN-M003-02 a 04 · **Plano:** §7
- Formulário de amostra, só no desenvolvimento.
- **Pronto quando:** há teste para cada situação da §6 da spec, os envios duplos são bloqueados, e "Continuar vendo" seguido de salvar repete o conflito.

**Registro**
- Arquivos: `lib/shared/forms/` (`record_form_cubit.dart`, `record_form_scaffold.dart`, `record_detail_cubit.dart`, `record_detail_scaffold.dart`), `lib/app/sample/`, `areas.dart` (`appAreas(forms)`), `test/shared/forms/`.
- Contrato para as features: `V` são os valores lidos, em um record; campo numérico guarda o `ParseResult`. `save` devolve o `id` e lança `AppError`; `reload` devolve valores e versão.
- A amostra aparece em "Mais" só no desenvolvimento, com botões que provocam sem rede, resposta perdida, nome repetido, demora, alteração e exclusão "pelo web".
- Textos dos diálogos de conflito e de resultado desconhecido: os do design.
- `tool/check.sh` verde, com cada situação da §6 sobre a amostra.

## T008 — Conexão e retorno do segundo plano
**Situação:** Concluída (28/12/2026) · **Depende de:** T006, T007 · **Cobre:** RF-M003-19, RF-M003-20, CA-M003-04 · **Plano:** §8
- **Pronto quando:** os testes cobrem os dois textos da faixa, volta antes e depois de 30 s, e formulário intocado.

**Registro**
- Arquivos: `lib/shared/connection/` (`connection_status_cubit.dart`, `connection_banner.dart`, `resume_refresher.dart`), `lib/core/network_signals.dart`, `lib/infrastructure/http/reachability_client.dart`, `lib/infrastructure/connection/network_interface.dart`, injeção, casca, "Mais" e as bases de lista, detalhe e formulário; `test/shared/connection/`.
- A faixa entra sozinha nas bases: a tela de cada spec não precisa incluí-la.
- O estado "sem resposta" vem do cliente HTTP (`ReachabilityClient`): erro de rede ou resposta 5xx liga, qualquer outra resposta desliga.
- No retorno, a lista relê até o ponto carregado, para manter a rolagem; o detalhe relê o registro.
- Pacote: `connectivity_plus` 7.3.2.
- `tool/check.sh` verde: os dois textos, 29 s e 30 s, tela escondida e formulário intocado. Modo avião em aparelho fica para a T011.

## T009 — Guarda de rascunho
**Situação:** Concluída (28/12/2026) · **Depende de:** T005 · **Cobre:** RN-M003-06, CA-M003-05 · **Plano:** §9
- **Pronto quando:** o rascunho sobrevive a um novo início, uma conta não lê o da outra, arquivo corrompido não impede a abertura, e sair avisa e apaga.

**Registro**
- Arquivos: `lib/core/draft_store.dart`, `lib/infrastructure/drafts/file_draft_store.dart`, injeção (registrado em `LocalData`), `more_page.dart`, `router.dart`, `start.dart`, `test/infrastructure/drafts/`, `test/app/shell/sign_out_draft_test.dart`.
- Arquivo em `<suporte>/drafts/<conta>/<tipo>.json`. As operações são feitas em fila, para a gravação automática da M008 não se atropelar.
- `tool/check.sh` verde. A ligação de `clear()` com `LocalData` está na injeção e não tem teste próprio.
- **Para a M008:** a limpeza de `LocalData` também roda quando a sessão expira sem formulário aberto (RN-M002-03), e leva o rascunho junto.

## T010 — Telas da 002 no tema
**Situação:** Concluída (28/12/2026) · **Depende de:** T004, T005, T007 · **Cobre:** RNF-M002-01, RN-M003-05
- **Pronto quando:** login, abertura, senha, sessão expirada e conexão seguem as imagens do design, e **todos** os testes da 002 continuam passando.

**Registro**
- Arquivos: telas de `lib/features/auth/presentation/` e `lib/features/connection/presentation/`, `app_theme.dart`, `app_typography.dart`, `app_icons.dart`, `cf_field.dart` (`readOnly`, `onSubmitted`), `cf_overlays.dart`, testes e goldens.
- `MessageBox` e `SubmitButton` saíram: entram `CfNote` e `CfButton`. `pendingStyle` foi removida; o teste de estilo vale para `lib/` inteiro.
- Testes da 002: mudaram os localizadores (`CfField`, `CfButton`, fechar pela dica "Fechar"), não o que verificam. Todos passam.
- Goldens da conexão regravados com o tema, conferidos contra o design.
- Defeitos achados e corrigidos: os estilos do design não declaravam a família da fonte, e botão, cabeçalho e aviso não usariam a SF no iOS; o fechar da folha usava `pop`, que ignora o `PopScope` e fecharia a sessão expirada durante o envio.
- **Para as próximas specs:** o `go_router` descarta o `extra` quando o roteador se atualiza. Não depender dele depois da abertura; preferir o `id` no caminho.
- `tool/check.sh` verde.

## T011 — Validação
**Situação:** Concluída (28/12/2026) · **Depende de:** T001 a T010 · **Cobre:** RNF-M003-02, CA-M003-02, 04, 06, 07
- Nos dois sistemas: leitor de tela no formulário de amostra, aparelho em inglês, modo avião, gesto de voltar e reduzir movimento.
- **Pronto quando:** cada item tem evidência com data e aparelho ou está como **não verificado**, a tabela da §10 da spec está preenchida, e o índice está em `in_validation`.

**Registro**
| Item | Android | iOS |
| --- | --- | --- |
| Leitor de tela no formulário de amostra | **Não verificado** com TalkBack | **Não verificado** com VoiceOver |
| Aparelho em inglês | Parcial: 28/12/2026, emulador Android 16 em `en-US`, login exibido em pt-BR. Formulário e números **não verificados** | **Não verificado** |
| Modo avião | **Não verificado** | **Não verificado** |
| Gesto de voltar | **Não verificado** | **Não verificado** |
| Reduzir movimento | **Não verificado** | **Não verificado** |

- **A conferir primeiro:** no emulador, `adb shell input text` deixou só o primeiro caractere no e-mail e na senha. O emulador estava com carga acima de 30 e chegou a mostrar "não está respondendo", e a revisão do `CfField` não achou causa no código. Não ficou provado que é só o emulador: digitar à mão em aparelho antes de aprovar.
- Ainda no emulador, a árvore de acessibilidade do login mostrou rótulo em todos os controles e "Mostrar" com cerca de 50 × 48 dp.
- A validação parou porque a máquina (8 GB) não sustentou o emulador.
- Pacotes, em 28/12/2026: APK `prod` release sem a galeria e sem a amostra; APK `dev` e build de simulador iOS compilam. Nada foi executado no iOS.
- Testes de contrato contra o Supabase local: 11 verdes em 28/12/2026.
- Também falta ver em aparelho iOS o botão "Avançar"/"Concluir" do teclado numérico (decisão da T004).
- Teste novo: `CA-M003-06` em `test/shared/forms/record_form_test.dart`.

**Teste em aparelho (confirmado pelo usuário em 28/12/2026)**

O usuário informou ter testado em aparelho Android e iOS, com todos os itens abaixo aprovados. Modelos e versões do sistema não foram informados. Não há captura nem log: a evidência é a declaração dele. Substitui, para estes itens, a tabela e as ressalvas acima.

| Item | Android | iOS |
| --- | --- | --- |
| Digitar e-mail e senha no login | Aprovado | Aprovado |
| Leitor de tela no formulário de amostra | Aprovado (TalkBack) | Aprovado (VoiceOver) |
| Aparelho em inglês, com `1234,5` | Aprovado | Aprovado |
| Salvar em modo avião | Aprovado | Aprovado |
| Gesto e botão de voltar, reduzir movimento | Aprovado | Aprovado |
| Botão "Avançar"/"Concluir" do teclado numérico | — | Aprovado |

**Conferência no arquivamento, em 28/12/2026:** `tool/check.sh` com código 0, 500 testes verdes e análise sem apontamentos. Testes de contrato não reexecutados.
