# Constituição — controla-fluxo-3d-app

Regras permanentes do aplicativo. Decisões de produto (`DM…`) estão em [`docs/prompts/README.md`](../prompts/README.md#decisões); as técnicas (`DA…`), em [`project/architecture.md`](project/architecture.md); o catálogo de specs, em [`index.md`](index.md).

## 1. Produto

Aplicativo iOS e Android do Controla Fluxo 3D: calcula custo e preço de peças impressas em 3D, mantém o catálogo e registra vendas. Usa o mesmo projeto Supabase do sistema web, com as mesmas contas e os mesmos dados. Uso próprio, sem loja aberta.

## 2. Fontes, em ordem

1. `spec.md`, `plan.md` e `tasks.md` aprovados da funcionalidade.
2. [`docs/prompts/`](../prompts/README.md): entrada das specs `M…`, decisões e [contrato com o Supabase](../prompts/supabase-contract.md).
3. [`docs/web/sdd/`](../web/sdd/index.md): regras de negócio `RN-NNN-xx`. Cópia só para leitura; **não editar**.
4. [`docs/design-controla-fluxo-3d/`](../design-controla-fluxo-3d/README.md): aparência, disposição e textos. Valores nas telas são exemplos.

A pasta `001-foundation` planeja a M001, e assim por diante. Os IDs de requisito mantêm o `M` (`RF-M001-01`). IDs sem `M` são do web.

## 3. Arquitetura

- Organização por feature: `domain/`, `data/` e `presentation/`. A árvore está no [README dos prompts](../prompts/README.md#estrutura).
- `domain/` é Dart puro: não importa Flutter, Supabase nem JSON.
- O cliente Supabase só aparece em `data/` e `infrastructure/`.
- A tela recebe entidade, nunca a linha do banco.
- BLoC ou Cubit fala com a **interface** do repositório. Caso de uso só existe quando coordena mais de uma dependência (DA1).
- A dependência entre features tem um só sentido. `printers` usa `materials`; o contrário é proibido.
- Injeção por construtor, com `get_it` e `injectable`. `getIt` só é chamado em `app/`.
- Uma dependência só entra na spec que passa a usá-la.

## 4. Banco

- O repositório web é o dono do banco. **Aqui não há migrations.** O que faltar vira pendência para o web.
- Toda alteração leva `id` e `version`. Zero linhas: consultar de novo; existe é conflito, não existe foi excluído.
- Função de gravação devolve o `id`, e a tela relê o registro.
- Soma e contagem vêm do banco, nunca de lista baixada.
- Leitura pode repetir em falha de rede. **Gravação nunca.**
- Desenvolvimento e testes nunca usam o banco de produção.

## 5. Números e datas

- Decimal trafega como texto e só é calculado em `core/decimal_math.dart`. `double` é proibido para dinheiro, peso, potência e percentual; a única exceção é medida e posição na tela.
- Vazio é "não informado" (`—`), nunca zero.
- Arredondamento só na exibição ou onde a regra mandar.
- Interface em pt-BR, BRL e fuso `America/Sao_Paulo`, qualquer que seja o aparelho.

## 6. Segurança

- O aplicativo só conhece a URL e a chave `sb_publishable_`. Chave secreta e conexão do banco não entram no código, no Git nem no GitHub Actions.
- Sessão só no armazenamento seguro.
- Log de produção sem dado de negócio, e-mail, token ou corpo de requisição.
- Texto original de erro nunca chega à tela.

## 7. Interface

- Nenhuma tela define cor, fonte ou espaço: usa `context.colors`, `AppText`, `AppSpacing` e os componentes `Cf…`. Componente novo entra em `shared/components/` e na galeria.
- Componentes recebem texto formatado; quem formata é `shared/format/`.
- Toda tela com dados prevê carregando, vazio, erro com nova tentativa e sucesso.
- Sucesso só depois da resposta do Supabase, em aviso breve. Erro fica na tela até ser resolvido.
- Ação destrutiva confirma com o nome do registro e a consequência.
- A partir de 360 px e com fonte em 200%, sem cortar valor. Toque de 48 × 48, contraste AA, VoiceOver e TalkBack.

## 8. Testes

| O quê | Como |
| --- | --- |
| Regra, mapper, formato | unitário |
| BLoC e Cubit | `bloc_test` com `mocktail` |
| Tela | teste de widget, inclusive em 360 px com fonte em 200% |
| Consulta e gravação | teste de contrato no Supabase local (no CI, num projeto hospedado só de teste), marcado `contract` |
| Fluxo crítico | `integration_test` |

- O nome do teste traz o ID do critério ou requisito que prova.
- Teste ignorado não conta como evidência. O que só dá para conferir em aparelho é registrado como verificação manual, com data e aparelho.

## 9. Convenções

- Documentos e conversas em pt-BR; código, rotas, arquivos e logs em inglês.
- Conventional Commits, escopo em inglês e descrição em pt-BR, com o ID da tarefa e sem assinatura: `feat(auth): cria tela de login [T005]`.
- Branch `feat/NNN-slug`, a partir de `develop`. Um commit por tarefa.
- Só o `spec-flutter-archive` move pastas para `archive/` e atribui `completed`.
