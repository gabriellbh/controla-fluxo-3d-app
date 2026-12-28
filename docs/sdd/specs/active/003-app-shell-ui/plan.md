# 003 — Plano técnico

[Spec](spec.md) · [Tarefas](tasks.md)

## 1. Pacotes novos

| Pacote | Uso |
| --- | --- |
| `lucide_icons_flutter` | ícones, só em `app_icons.dart` |
| `intl`, `flutter_localizations` | calendário e textos do sistema em pt-BR |
| `connectivity_plus` | faixa de sem conexão |
| `path_provider` | pasta privada do rascunho |

## 2. Código do design

Copiar de `docs/design-controla-fluxo-3d/flutter/lib/` o tema, os componentes e a galeria. Em 27/12/2026, a análise no Flutter 3.47.8 deu um aviso e quatro sugestões, sem erro. **Ajustes ao copiar:**

| Onde | Ajuste |
| --- | --- |
| `cf_profit_ledger.dart` | remover a importação sem uso |
| `cf_list_row.dart`, `cf_overlays.dart` | aplicar as quatro sugestões |
| `app_theme.dart` | trocar as cores escritas à mão pelos tokens |
| `CfField` | aceitar tipo de teclado, `autofillHints`, limite de caracteres e desligar correção; trocar o filtro de caracteres pelo formatador da §5 |
| `CfSelectField` | aceitar erro e ação de limpar |
| `CfNavBar` | receber os itens, em vez da lista fixa |
| `CfListRow` | aceitar uma situação na linha do título, como "Incompleta" em Impressoras |
| `CfSummaryBar` | `onExpand` opcional: em Novo rolo não há o que expandir |
| `CfKeyValue`, `CfListRow`, `CfHeroValue` | aceitar o texto falado do valor |

**Componentes novos**, com exemplos na galeria: `CfTabHeader` (título de aba e ações), `CfFilterButton` (com a contagem), `CfActionSheet` (menu de ações), `CfDateField`, `CfDurationField`, `showCfConfirm`.

A galeria e a tela de amostra só entram no pacote de desenvolvimento: a rota é criada por uma condição constante sobre `APP_ENV`, para o compilador remover o código em produção.

## 3. Casca e rotas

- `appAreas` (DA8), em `lib/app/areas.dart`: cada área traz rota, rótulo, ícone, lugar (`tab` ou `more`), sub-rotas e um widget opcional para a segunda linha em "Mais".
- `StatefulShellRoute.indexedStack` com um ramo por aba. As áreas de "Mais" ficam no ramo `/more`, embora a rota seja `/materials` ou `/printers`; são abertas por empilhamento, e voltar leva a "Mais".
- Formulário usa o navegador raiz, em tela cheia vinda de baixo, acima da barra.
- Uma só aba: a casca não desenha a barra.
- `/` redireciona à primeira aba. A M012 troca isso pela tela de Início.
- Rotas fixas (`new`, `types`) vêm antes de `:id`. Um `id` que não é UUID abre a tela de registro inexistente, sem consultar o banco.
- **Voltar:** `PopScope` no formulário; folha e diálogo são rotas e fecham primeiro.

## 4. Formatos

`shared/format/` com uma função por linha da §4 da spec. A entrada é `Decimal`, `int` ou data. O arredondamento usa `decimal_math`, e os separadores são montados sobre o texto: o `intl` do Dart passa por `double` e não serve para valor.

`spoken.dart` devolve o texto do leitor de tela onde o visual não basta: `R$ 0,1100/g` → "R$ 0,1100 por grama"; `80 W` → "80 watts"; `—` → "não informado".

**Vetores:** `test/fixtures/web_formats.json`, com entrada e saída copiadas de `format.test.ts` do web, inclusive negativos e espaço não separável.

## 5. Campos

- `DecimalInputFormatter`: compara o texto antes e depois. Um só caractere novo, `.`, vira `,` (ou some, em campo inteiro). Mais de um caractere novo é colagem: tira `R$` e espaços e mantém o resto para `parseDecimal` decidir.
- `DecimalFieldController`: ao perder o foco, valor válido ganha milhar e casas; ao receber, volta a `toInputText`. Texto inválido não é alterado.
- `fieldRules.dart`: regras puras que devolvem mensagem ou `null`: obrigatório, tamanho, faixa decimal, inteiro, duração e data. "Hoje" é o de São Paulo, por função única que recebe o relógio.
- Data usa o calendário do Flutter em pt-BR nos dois sistemas.

## 6. Listas

`PagedListCubit<T, F>` em `shared/lists/`:

```text
PagedListState { items, total, filters, search, status, moreStatus }
status:     loading | ready | refreshing | failed(AppErrorCode)
moreStatus: idle | loading | failed
```

- Cada carga leva um número de sequência; resposta de número antigo é descartada.
- Repetidos são removidos pelo `id`. O fim é decidido pelo total e por página vazia, não pela quantidade na tela.
- Escuta `RecordChanges` da própria entidade e relê em segundo plano, **até o ponto já carregado**, para manter a rolagem.
- `PagedListView` desenha os estados da §5 da spec, com puxar para atualizar.

`RecordChanges` (DA7): fluxo em `core/records.dart` com `entity` e `id`. O repositório publica depois da gravação confirmada.

## 7. Formulários

`RecordFormCubit<Values>` em `shared/forms/`:

```text
RecordFormState { initial, values, target?, errors, outcome }
outcome: editing | saving | saved(id) | failed | unknownResult | conflict | deleted | sessionExpired
```

- `target` é `id` e versão da abertura; ausente na criação. Nada o troca, a não ser "Recarregar".
- `dirty` compara valores **lidos**, não o texto: `100` e `100,00` são iguais.
- `duplicate` e `missingReference` são oferecidos primeiro à tela, que pode ligá-los a um campo; o resto vai ao aviso no topo.
- `RecordFormScaffold`: cabeçalho, faixa de conexão, aviso, rodapé, `PopScope` e registro em `OpenForms`, da 002.
- Detalhe usa `RecordDetailCubit`, com `loading`, `ready`, `refreshing`, `failed` e `missing`.

## 8. Conexão e retorno

- `ConnectionStatusCubit`: sem interface de rede é "sem conexão". `unavailable` em uma leitura também liga a faixa; a próxima resposta do Supabase a desliga.
- `ResumeRefresher`, na casca: ao voltar após 30 s, avisa a tela visível. Lista e detalhe se inscrevem; formulário, não. A conferência de perfil da 002 continua em toda volta.

## 9. Rascunho

- `DraftStore`, interface em `core/`: `read`, `write`, `delete` e `exists`, por conta e tipo.
- `FileDraftStore`: um JSON com versão, na pasta de suporte do aplicativo, gravado em arquivo temporário e renomeado. Versão desconhecida ou arquivo ilegível é tratado como ausente e apagado.
- Registrado em `LocalData` da 002, para ser apagado na saída. O diálogo "Sair e apagar o rascunho" passa a funcionar.
- Aqui só a guarda e os testes. O uso, com gravação automática, é da M008.

## 10. Testes

| Prova | Tipo |
| --- | --- |
| Formatos contra os vetores do web; formatador; regras | unitário |
| `PagedListCubit`: resposta fora de ordem, repetido, falha ao carregar mais | bloc |
| `RecordFormCubit`: cada resultado; versão que não muda | bloc |
| Voltar com folha, com formulário alterado e enquanto salva | widget |
| Galeria em 360 px, fonte em 100% e 200%, sem estouro; toque e rótulos por `meetsGuideline` | widget |
| Áreas falsas: uma aba, várias, área ausente | widget |
| VoiceOver, TalkBack, teclado em inglês, reduzir movimento | manual |

O formulário de amostra usa um repositório falso, que simula conflito, exclusão, falta de rede e demora.

## 11. Riscos

| Risco | Resposta |
| --- | --- |
| Reler até o ponto carregado em lista longa pesa | Lê em um só intervalo, até 100 itens; acima disso, só recarrega ao puxar e avisa que há mudanças. |
| Gesto de voltar do Android com prévia ignora `PopScope` mal configurado | Teste manual com o gesto ligado. |
| `CfField` com muitos parâmetros | Campos prontos (`MoneyField`, `WeightField`) escondem a configuração das telas. |
