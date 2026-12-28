# 002 — Login e CLI de usuários

**Status:** `completed` · **Arquivada em:** 23/12/2026 · **Plano aprovado em:** 23/12/2026 · **Depende de:** 001 (arquivada) · **Entrada:** [`docs/prompts/specs/002-auth-user-cli.md`](../../../../../prompts/specs/002-auth-user-cli.md)

## 1. Objetivo

Permitir que só pessoas autorizadas usem o sistema, com contas administradas por comandos no Docker.

## 2. Escopo

**Inclui:** login, sessão, saída, troca da própria senha e administração de contas pelo CLI.

**Não inclui:** cadastro público, login social, recuperação por e-mail, autenticação em dois fatores, papéis, tela de administração de usuários, menu lateral (003) e Dashboard (012).

**Relação com a 001:** a tela de conexão deixa de ser pública e vira a página inicial provisória, visível só após o login. O aviso de Supabase indisponível ou chave recusada (RF-001-18) passa a aparecer também na tela de login. As demais regras da 001 continuam valendo.

## 3. Pessoas e permissões

| Ação | Administrador (CLI) | Usuário ativo | Conta desativada ou excluída | Visitante |
| --- | --- | --- | --- | --- |
| Entrar no sistema | — | Sim | Não | Não |
| Ver o nome dos usuários | Sim | Sim | Não | Não |
| Ler e gravar dados de negócio | — | Sim, todos | Não | Não |
| Trocar a própria senha | — | Sim | Não | Não |
| Criar, listar, desativar e excluir contas | Sim | Não | Não | Não |
| Redefinir a senha de outra pessoa | Sim | Não | Não | Não |

Administrador é quem tem o `.env` com a chave secreta.

## 4. Requisitos funcionais

### Acesso web

- **RF-002-01** — A tela de login tem e-mail, senha, mostrar/ocultar senha e botão Entrar.
- **RF-002-02** — Todas as demais telas exigem login. Quem não entrou vai para o login e, depois, volta à página que tentou abrir. Só endereços internos são aceitos como destino.
- **RF-002-03** — A sessão permanece após atualizar ou reabrir o navegador e é renovada enquanto válida.
- **RF-002-04** — O menu do usuário mostra nome e e-mail e permite trocar a senha e sair.
- **RF-002-05** — Trocar a senha exige a atual, a nova e a confirmação.
- **RF-002-06** — Ao sair, os dados em memória são descartados; o botão Voltar não mostra informações do sistema. A saída encerra só a sessão deste navegador, em todas as abas.
- **RF-002-07** — Se a sessão expirar com um formulário aberto, avisar e pedir novo login sobre a tela, mantendo o que foi digitado. Se a pessoa entrar com outra conta ou sair, avisar que o conteúdo será descartado.
- **RF-002-08** — A tela de login orienta: "Esqueceu a senha? Fale com o administrador". A redefinição é feita pelo CLI.

### CLI

| Comando | O que faz |
| --- | --- |
| `user create --name <nome> --email <e-mail>` | Cria a conta, já liberada para login. |
| `user list` | Lista nome, e-mail, situação, criação e último acesso. |
| `user reset-password --email <e-mail>` | Define nova senha. |
| `user disable --email <e-mail>` | Bloqueia o acesso. |
| `user enable --email <e-mail>` | Libera o acesso. |
| `user delete --email <e-mail>` | Remove a conta, após confirmação. |
| `help` | Mostra comandos e exemplos. |

- **RF-002-09** — A senha é pedida de forma oculta e com confirmação. Com `--generate-password`, é gerada pelo CLI e exibida uma única vez.
- **RF-002-10** — Para automação, `--password-stdin` lê a senha pela entrada padrão. `--password` é recusado com explicação, para a senha não ficar no histórico do terminal.
- **RF-002-11** — Cada comando termina com mensagem clara e código de saída diferente de zero em caso de erro.
- **RF-002-12** — Tratar com mensagem própria: e-mail inválido, e-mail já cadastrado, conta inexistente, senha fraca, credencial administrativa inválida e Supabase indisponível. Também: banco sem a atualização desta spec, com orientação de rodar `db migrate`.
- **RF-002-13** — Desativar ou excluir a última conta ativa exige confirmação específica, avisando que ninguém conseguirá entrar. Em automação, exige `--allow-last-account`; `--yes` sozinho não basta.
- **RF-002-14** — `user delete` pede para digitar o e-mail da conta. Em automação, exige `--yes`. *(Detalha a confirmação pedida na entrada.)*
- **RF-002-15** — `user list` sinaliza conta sem perfil, e `user enable` a recupera. *(Incluído no planejamento: restaurar um backup antigo pode deixar um login sem perfil.)*

## 5. Requisitos não funcionais

- **RNF-002-01** — Telas em WCAG AA, uso completo por teclado e erros anunciados a leitores de tela.
- **RNF-002-02** — Telas funcionam a partir de 360 px de largura, sem rolagem lateral.
- **RNF-002-03** — Gerenciadores de senha preenchem os formulários, e colar senha é permitido.
- **RNF-002-04** — Cada chamada do CLI ao Supabase desiste após 10 segundos.

## 6. Regras

- **RN-002-01** — O e-mail é único, sem diferenciar maiúsculas de minúsculas.
- **RN-002-02** — A senha tem no mínimo 10 caracteres.
- **RN-002-03** — Todo usuário ativo tem o mesmo acesso a todos os dados.
- **RN-002-04** — Conta desativada ou excluída perde acesso aos dados na próxima operação, mesmo com sessão aberta. O bloqueio vale no banco, não só na tela.
- **RN-002-05** — Erro de login é sempre genérico ("E-mail ou senha inválidos"), sem revelar se a conta existe ou está desativada.
- **RN-002-06** — Redefinir a senha pelo CLI encerra a renovação das sessões anteriores dessa conta.
- **RN-002-07** — Excluir um usuário não exclui registros de negócio. O nome de quem os criou continua visível.
- **RN-002-08** — Senhas, chaves e tokens nunca aparecem em logs. A senha gerada é exibida só no terminal de quem executou o comando.
- **RN-002-09** — O e-mail de uma conta excluída pode ser reutilizado. A conta nova é outra pessoa e não herda o histórico.

**Limite da RN-002-06:** o acesso já emitido continua válido até expirar, em até 1 hora no padrão do Supabase. Para cortar na hora, use `user disable`.

### Validação dos campos

| Campo | Regra | Mensagem |
| --- | --- | --- |
| E-mail | Obrigatório, formato válido, sem espaços nas pontas | "Informe um e-mail válido." |
| Senha (login) | Obrigatória, sem conferir tamanho | "Informe a senha." |
| Senha atual | Obrigatória; precisa estar correta | "A senha atual está incorreta." |
| Senha nova | 10 caracteres ou mais; até 72 bytes, limite do Supabase | "Use pelo menos 10 caracteres." / "A senha é longa demais." |
| Senha nova | Diferente da atual | "A nova senha deve ser diferente da atual." |
| Confirmação | Igual à nova | "As senhas não são iguais." |
| Nome (CLI) | 1 a 100 caracteres após remover espaços das pontas, sem caracteres de controle | "Informe um nome de até 100 caracteres." |

A senha nunca é alterada: espaços nas pontas contam. Na entrada padrão, só a quebra de linha final é removida.

## 7. Telas

| Tela | Endereço | Acesso |
| --- | --- | --- |
| Login | `/login` | Público; quem já entrou é levado ao início |
| Trocar senha | `/account/password` | Usuário ativo |
| Início provisório (conexão) | qualquer outro endereço | Usuário ativo |

| Situação | Conteúdo |
| --- | --- |
| Verificando a sessão | Skeleton, sem mostrar dado nem piscar o login |
| Enviando | Botão desativado com texto de progresso; sem envio duplicado |
| Login recusado | "E-mail ou senha inválidos", mantendo o e-mail e com foco no aviso |
| Muitas tentativas | "Muitas tentativas. Aguarde alguns minutos e tente de novo." |
| Supabase indisponível | "Não foi possível conectar ao banco de dados" e "Tentar novamente" |
| Senha trocada | Confirmação na tela; a pessoa continua conectada |
| Sessão expirada | Diálogo com o e-mail fixo, campo de senha, "Entrar" e "Sair" |
| Acesso removido | Volta ao login com "Seu acesso foi encerrado. Fale com o administrador." |

- O diálogo de sessão expirada cobre o conteúdo com fundo opaco.
- Sair da troca de senha com campos preenchidos pede confirmação.
- "Sair" não pede confirmação, exceto com formulário alterado.
- Não há listagem na interface; o estado vazio não se aplica.

## 8. Critérios de aceite

- **CA-002-01** — Um usuário criado pelo Docker entra no sistema sem confirmar e-mail.
- **CA-002-02** — Não é possível criar conta pelo navegador, nem chamando o Supabase diretamente com a chave pública.
- **CA-002-03** — Abrir `/sales` sem login leva ao login e, após entrar, a `/sales`.
- **CA-002-04** — Dois usuários diferentes veem e editam os mesmos registros.
- **CA-002-05** — Após desativar uma conta com sessão aberta, a próxima leitura ou gravação dela é negada.
- **CA-002-06** — Criar conta com e-mail existente falha com mensagem clara e não altera a conta original.
- **CA-002-07** — Após redefinir a senha, só a nova funciona.
- **CA-002-08** — Excluir quem registrou uma venda mantém a venda e o nome do autor.
- **CA-002-09** — Com um formulário preenchido e a sessão expirada, entrar de novo mantém o que foi digitado.
- **CA-002-10** — Após sair, Voltar mostra o login, e as outras abas também saem.
- **CA-002-11** — `--yes` sozinho não desativa nem exclui a última conta ativa.
- **CA-002-12** — Senhas e chaves não aparecem na saída dos comandos, exceto a senha gerada, uma vez.

A leitura negada devolve zero registros, que é como o banco aplica a regra; a gravação devolve erro. A tela trata os dois casos como acesso removido.

CA-002-04 e CA-002-08 são provados aqui com uma tabela de teste, pois ainda não há tabela de negócio. **A spec 011 deve repetir a CA-002-08 com vendas reais.**

## 9. Pontos confirmados

- Não há troca obrigatória de senha no primeiro acesso.
- "Sair" encerra só o navegador atual.
- A tela de conexão é a página inicial provisória até a 003.
- O e-mail de conta excluída pode ser reutilizado (RN-002-09).

Não há pendência de requisito. As pendências técnicas estão no [`plan.md`](plan.md#10-pendências-técnicas).
