# Specs — Aplicativo mobile do Controla Fluxo 3D

Specs **descritivas** do aplicativo para iOS e Android: o que ele deve fazer, com quais regras e como saber que ficou pronto. Plano técnico e tarefas vêm depois, spec por spec, como no web.

O aplicativo usa o **mesmo projeto Supabase** do sistema web: mesmas contas, mesmos dados, mesmas permissões.

## Fontes e precedência

1. Este README e as specs `M…` desta pasta: o que é próprio do aplicativo.
2. [`supabase-contract.md`](supabase-contract.md): como ler e gravar no banco.
3. **Specs implementadas do web**, copiadas em [`docs/web/sdd/`](../web/sdd/index.md): as regras de negócio (`RN-NNN-xx`) valem sem mudança. As specs `M…` as citam e não as repetem. Quando uma spec posterior substitui a anterior, vale a posterior (exemplo: a 009 substitui a RN-008-18).
4. [`constitution.md`](../web/sdd/constitution.md) e [`architecture.md`](../web/sdd/project/architecture.md) do web: decisões `D13` a `D91`, que explicam o banco.
5. Design aprovado em 27/12/2026, em [`docs/design-controla-fluxo-3d/`](../design-controla-fluxo-3d/README.md): vale para aparência, disposição e textos de tela. Os **valores** nas telas são exemplos; regra e dado inicial vêm das specs e do banco.

Se o design não mostra algo que a spec exige, a spec vale, e a tela é completada com os componentes existentes.

**Cuidado:** `docs/prompts/specs/`, no repositório web, é a entrada original e usa os mesmos IDs com texto às vezes diferente. Dali valem só as decisões `D1` a `D12`, o glossário e os exemplos de referência. Essa pasta não foi copiada, e links para ela dentro de `docs/web/` não abrem aqui.

Onde as specs do web descrevem tela, menu, endereço de página, teclado ou Docker, vale o que está aqui. Se uma spec de entrada e o banco divergirem, vale o banco, que é o que está em produção.

## Decisões

| ID | Decisão | Motivo |
| --- | --- | --- |
| DM1 | **Flutter**, um só código para iOS e Android. | É a stack já usada nos outros aplicativos. O custo é portar o motor de cálculo para Dart (DM5). |
| DM2 | Repositório próprio, `controla-fluxo-3d-app`. | Ferramentas, versões e publicação são outras. |
| DM3 | O repositório web continua **dono do banco**. O aplicativo não tem migrations. | Dois donos do esquema divergem. Função nova nasce em spec do web. |
| DM4 | O aplicativo fala direto com o Supabase, só com a chave pública. | Mantém a D2. A segurança já está no banco (RLS). |
| DM5 | O motor de cálculo é portado e conferido por **vetores gerados pelo motor web**. | O banco não refaz contas (D54). Se os motores divergirem, os dois gravam números diferentes. |
| DM6 | Decimais trafegam como texto e viram tipo decimal; nunca `double`. | Mantém a D34. |
| DM7 | Ler e gravar exigem conexão. Não há fila de gravação offline. | Evita conflitos e a falsa impressão de que salvou. |
| DM8 | Rascunho de simulação e de venda é guardado no aparelho. | O sistema encerra aplicativos em segundo plano, e o formulário é longo. |
| DM9 | O aplicativo atende **uma só instalação**: o projeto Supabase é definido no build, por ambiente. | É de uso próprio. Não há tela para informar URL e chave. |
| DM10 | Contas continuam criadas só pelo CLI. | Mantém a D3. |
| DM11 | O aplicativo exporta backup, mas **não importa**. | A importação substitui os dados de todos; é operação de computador. |
| DM12 | Só celular em retrato e tema claro na primeira versão. | Tablet abre com o mesmo layout, sem adaptação. |
| DM13 | Distribuição só por **teste interno**, no TestFlight e no canal interno do Google Play. | É de uso próprio, e não há cadastro aberto. |
| DM14 | O planejamento, a implementação e o arquivamento usam os agentes `spec-flutter-*` do `dot-beauty-app`. | Mesmo fluxo SDD já em uso. |

| DM15 | Identificador `br.com.controle3d` nos dois sistemas, com o sufixo `.dev` no desenvolvimento. | O Android não aceita hífen no identificador. Não muda depois do primeiro envio às lojas. |
| DM16 | Integração contínua no GitHub Actions. | O repositório já está no GitHub. |
| DM17 | Biometria, foto da etiqueta e rascunho em cadastros curtos ficam fora da primeira versão. | O bloqueio do aparelho já protege, e os cadastros são curtos. |

DM1, DM2, DM9 e DM13 a DM17 foram confirmadas em 27/12/2026.

## Stack

Segue o padrão dos agentes: Clean Architecture, BLoC, `get_it` com `injectable` e `go_router`. Os demais pacotes são **proposta**, a fixar no planejamento da M001. Versões ficam no `pubspec.lock`.

| Responsabilidade | Tecnologia |
| --- | --- |
| Estado | `flutter_bloc` |
| Injeção | `get_it` e `injectable` |
| Navegação | `go_router` |
| Dados, login e arquivos | `supabase_flutter` |
| Decimais | `decimal`, só em `core/decimal_math.dart` |
| Entidades e mapeamento | `freezed` e `json_serializable` |
| Sessão | `flutter_secure_storage` |
| Formatos | `intl` |
| Testes | `flutter_test`, `bloc_test`, `mocktail`, `integration_test` |

Uma dependência só entra na spec que passa a usá-la.

## Estrutura

A mesma do web, para que quem conhece um encontre as coisas no outro.

```text
lib/
  app/              início, rotas, injeção, tema
  core/             decimal_math, erros, registros com versão
  infrastructure/   cliente Supabase, sessão segura, paginação
  shared/           componentes, formatos, campos, listas, formulários
  features/<nome>/
    domain/         entidades, regras puras e interfaces de repositório
    data/           datasource, mapper e repositório
    presentation/   telas, widgets e BLoCs
```

- `features`: `auth`, `connection`, `printers`, `materials`, `channels`, `settings`, `pricing`, `simulations`, `products`, `sales`, `dashboard`, `reports`, `backup`.
- `domain/` não importa Flutter nem Supabase. `pricing` tem só `domain/` (D50).
- O cliente Supabase só é usado em `data/` e `infrastructure/`.
- A dependência entre features tem um só sentido, o mesmo do web (D42, D47, D68, D73, D76, D78).
- A tela recebe entidade, nunca a linha do banco.

## Lista e ordem

O número acompanha o da spec web correspondente.

| # | Spec | Depende de | Web |
| --- | --- | --- | --- |
| M001 | [Fundação e ambientes](001-foundation.md) | — | 001 |
| M002 | [Login e sessão](002-auth.md) | M001 | 002 |
| M003 | [Navegação, interface e padrões comuns](003-app-shell-ui.md) | M001, M002 e design aprovado | 003 |
| M004 | [Impressoras](004-printers.md) | M003, M005 (tipos) | 004 |
| M005 | [Materiais e filamentos](005-materials.md) | M003 | 005 |
| M006 | [Configurações e canais](006-settings-sales-channels.md) | M003 | 006 |
| M007 | [Motor de cálculo em Dart](007-pricing-engine.md) | M001 | 007 |
| M008 | [Nova simulação e resultado](008-simulation.md) | M004 a M007 | 008 |
| M009 | [Histórico e comparação](009-simulation-history.md) | M008 | 009 |
| M010 | [Catálogo de produtos](010-products.md) | M008, M009 | 010 |
| M011 | [Vendas](011-sales.md) | M006, M007, M010 | 011 |
| M012 | [Início](012-dashboard.md) | M008, M010, M011 | 012 |
| M013 | [Relatórios e CSV](013-reports.md) | M011 | 013 |
| M014 | [Backup](014-backup.md) | M003 | 014 |
| M015 | [Distribuição por teste interno](015-release.md) | todas as da versão | — |

M005 vem antes da M004. A M007 pode andar em paralelo desde o início. Uma etapa só avança sem erro crítico nem teste essencial falhando.

**Primeira versão útil:** M001 a M011, distribuída só para teste interno. M012 a M014 completam a paridade.

## Regras que atravessam as specs

1. **Histórico não muda sozinho**, **vazio não é zero**, **arredondamento só no fim** e **embalagem não é cobrada duas vezes**: valem como no web.
2. O que é gravado pelo aplicativo abre no web sem diferença, e o contrário também.
3. Sucesso só aparece depois da resposta do Supabase.
4. Toda alteração leva a versão do registro. Ninguém sobrescreve em silêncio.
5. Nenhum segredo entra no aplicativo. O que está no pacote é público.
6. Dado de negócio não vai para log, relatório de falha nem serviço de terceiros.

## Convenções

- `RF-M004-01` requisito, `RN-M004-01` regra, `CA-M004-01` critério de aceite. IDs sem `M` são do web.
- `PM…`: ponto técnico a verificar com protótipo antes de depender dele.
- Interface em pt-BR, BRL, sistema métrico e fuso `America/Sao_Paulo`, qualquer que seja a configuração do aparelho. Código, rotas e logs em inglês.
- Valores de exemplo são fictícios.

## Pontos técnicos a verificar

| ID | Verificar | Spec |
| --- | --- | --- |
| PM1 | `coluna::text` devolve texto exato no `supabase_flutter`, em `select` e em `rpc` que devolve tabela, junto com ordem, intervalo e contagem. | M001 |
| PM2 | Trocar a senha enviando `current_password`. Se o cliente Dart não tiver o campo, chamar o endpoint do Auth diretamente. | M002 |
| PM3 | Sessão no armazenamento seguro: sobrevive ao fechamento, e o que acontece ao reinstalar no iOS. | M002 |
| PM4 | O motor em Dart reproduz todos os vetores, dígito a dígito. | M007 |
| PM5 | Códigos de erro do Storage no cliente Dart. | M010 |
| PM6 | O web importa um backup gerado pelo aplicativo. | M014 |
| PM7 | Contar os rolos ativos e arquivados de cada tipo na mesma consulta da lista de tipos. | M005 |

## Fora do escopo

Publicação aberta nas lojas, mais de uma instalação por aplicativo, gravação offline, notificações push, widgets, tema escuro, layout próprio para tablet, biometria, cadastro e administração de contas, importação de backup, leitura de arquivos do fatiador e tudo o que já está fora do escopo no web. Esta pasta substitui só a exclusão de "aplicativo móvel" da lista do web.

## Como usar

Já feito: design aprovado, agentes `spec-flutter-*` e hook copiados do `dot-beauty-app`, cópia de `docs/sdd/` do web em `docs/web/sdd/` e planejamento da M001 à M005, em [`docs/sdd/`](../sdd/index.md).

1. Implemente na ordem do [índice](../sdd/index.md), com `claude --agent spec-flutter-builder`. Depois da validação, arquive com o `spec-flutter-archive`.
2. Antes de planejar uma spec, atualize `docs/web/sdd/` se o repositório web tiver mudado.
3. Planeje as próximas, uma por vez, com `claude --agent spec-flutter-planner`. Primeira mensagem, com o número e o arquivo da vez:

```text
Planeje a spec M006, em docs/prompts/006-settings-sales-channels.md.
Leia antes o README.md e o supabase-contract.md da mesma pasta.
As regras de negócio citadas como RN-NNN-xx estão em docs/web/sdd/specs/. A pasta docs/web é
referência: não a altere. O design está em docs/design-controla-fluxo-3d/.
O banco pertence ao repositório web: não proponha migrations. Se faltar algo nele, registre
como pendência para o web.
As decisões DM do README já estão tomadas. Confirme comigo só os "Pontos a confirmar" da spec
antes de escrever o plano.
```
