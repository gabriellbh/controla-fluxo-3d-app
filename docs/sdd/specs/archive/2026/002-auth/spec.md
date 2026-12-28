# 002 — Login e sessão

**Status:** `completed` · **Arquivada em:** 28/12/2026 · **Depende de:** 001 · **Entrada:** [M002](../../../../../prompts/002-auth.md) · **Web:** [002](../../../../../web/sdd/specs/archive/2026/002-auth-user-cli/spec.md)

## 1. Objetivo

Permitir que as contas do sistema web usem o aplicativo, com a sessão protegida no aparelho.

## 2. Escopo

**Inclui:** login, sessão, saída, perda de acesso e troca da própria senha.

**Não inclui:** cadastro, recuperação de senha, administração de contas (CLI do web), biometria (DM17) e as áreas em "Mais" (003).

## 3. Pessoas

| Ação | Conta ativa | Conta desativada ou excluída | Visitante |
| --- | --- | --- | --- |
| Entrar | Sim | Não | Não |
| Ver qualquer tela além do login | Sim | Não | Não |
| Trocar a própria senha | Sim | Não | Não |

Valem RN-002-01 a RN-002-05 e RN-002-08. O bloqueio é do banco; a tela só o acompanha.

## 4. Requisitos funcionais

- **RF-M002-01** — Login com e-mail, senha, "Mostrar" e "Ocultar", "Entrar" e "Esqueceu a senha? Fale com o administrador." Aceita os gerenciadores de senha.
- **RF-M002-02** — Depois do login, conferir o perfil. Sem perfil ativo, encerrar a sessão e mostrar o mesmo erro genérico (RN-002-05).
- **RF-M002-03** — Manter a sessão entre aberturas e renová-la. Ao abrir, mostrar "Verificando seu acesso" até saber se há sessão.
- **RF-M002-04** — Conferir o perfil ao abrir e ao voltar do segundo plano. Conta desativada: sair e avisar no login.
- **RF-M002-05** — "Mais" mostra nome, e-mail, "Trocar senha" e "Sair". É a tela inicial até a 003. Sair só pede confirmação se houver rascunho ou formulário alterado.
- **RF-M002-06** — Trocar a senha pede a atual, a nova e a repetição.
- **RF-M002-07** — Sessão expirada **com** formulário aberto: folha pedindo a senha, com o digitado mantido.
  - "Entrar e continuar" fecha a folha; a pessoa toca de novo em salvar.
  - "Usar outra conta" descarta o conteúdo e vai ao login. O aviso está na própria folha.
  - Fechar a folha mantém o formulário, sem salvar. A próxima operação volta a pedi-la.
- **RF-M002-08** — Sair encerra só a sessão deste aparelho e funciona sem rede.
- **RF-M002-09** — Sessão expirada **sem** formulário aberto: ir ao login com "Sua sessão expirou. Entre novamente."

## 5. Regras

- **RN-M002-01** — Sessão só no armazenamento seguro, fora do backup do aparelho.
- **RN-M002-02** — Falha de rede ao conferir o perfil **não** encerra a sessão. Só a resposta do banco sem o perfil encerra.
- **RN-M002-03** — Sair ou perder o acesso apaga dados em memória, imagens em cache e arquivos temporários.
- **RN-M002-04** — A primeira abertura depois de instalar não reaproveita sessão mantida pelo iOS.
- **RN-M002-05** — A imagem na troca de tarefas não é ocultada nesta versão.

### Validação

| Campo | Regra | Mensagem |
| --- | --- | --- |
| E-mail | obrigatório, formato válido; espaços nas pontas são removidos | Informe um e-mail válido. |
| Senha, no login | obrigatória, sem conferir tamanho | Informe a senha. |
| Senha atual | obrigatória e correta | A senha atual está incorreta. |
| Nova senha | 10 caracteres ou mais | Use pelo menos 10 caracteres. Faltam 5. |
| Nova senha | até 72 bytes em UTF-8 | A senha é longa demais. |
| Nova senha | diferente da atual | A nova senha deve ser diferente da atual. |
| Repetição | igual à nova | As senhas não são iguais. |

A senha nunca é alterada: espaços nas pontas contam. "Faltam 5" diz quantos caracteres restam ("Falta 1").

## 6. Telas

| Tela | Rota | Design |
| --- | --- | --- |
| Abertura | — | [Abertura](../../../../../design-controla-fluxo-3d/telas/7-acesso-e-estados/Abertura.png), sem o link "Continuar no protótipo" |
| Login | `/login` | [Login](../../../../../design-controla-fluxo-3d/telas/7-acesso-e-estados/Login.png) |
| Mais, provisória | `/more` | bloco da conta em [Mais](../../../../../design-controla-fluxo-3d/telas/6-cadastros/Mais.png) |
| Trocar senha | `/account/password` | [TrocarSenha](../../../../../design-controla-fluxo-3d/telas/7-acesso-e-estados/TrocarSenha.png) |
| Sessão expirada | folha | [SessaoExpirada](../../../../../design-controla-fluxo-3d/telas/7-acesso-e-estados/SessaoExpirada.png) |

| Situação | Conteúdo |
| --- | --- |
| Enviando | Botão bloqueado, com andamento |
| Login recusado | "E-mail ou senha inválidos." acima dos campos, com o e-mail mantido |
| Acesso encerrado | "Seu acesso foi encerrado. Fale com o administrador." |
| Muitas tentativas | "Muitas tentativas. Aguarde alguns minutos e tente de novo." |
| Sem rede no login | "Não foi possível conectar ao banco de dados." e o digitado mantido |
| Sem rede na abertura, com sessão | Entra, com a faixa de aviso de conexão |
| Senha trocada | Volta a "Mais" com "Senha trocada." A pessoa continua conectada |
| Sair com rascunho | [Diálogo do design](../../../../../design-controla-fluxo-3d/telas/7-acesso-e-estados/Sair.png). O rascunho só existe a partir da 003 |

## 7. Requisitos não funcionais

- **RNF-M002-01** — As telas passam para o tema na 003. Aqui já usam os rótulos, a ordem e os textos do design.
- **RNF-M002-02** — Erro anunciado pelo leitor de tela.

## 8. Critérios de aceite

- **CA-M002-01** — Uma conta criada pelo CLI entra no aplicativo e no web ao mesmo tempo.
- **CA-M002-02** — Senha errada, conta inexistente e conta desativada mostram a mesma mensagem.
- **CA-M002-03** — Após `user disable`, voltar ao aplicativo leva ao login com o aviso.
- **CA-M002-04** — Fechar e reabrir em modo avião mantém a sessão e mostra o aviso de conexão, não o login.
- **CA-M002-05** — Troca de senha com a atual errada é recusada; com a certa, a nova funciona nos dois sistemas (PM2).
- **CA-M002-06** — Depois de sair, nenhuma tela anterior é acessível, e outra conta não vê dado da primeira.
- **CA-M002-08** — Sessão expirada com o formulário de senha aberto mostra a folha e mantém o digitado; fechá-la também mantém.

### Adiado, fora desta entrega

- **CA-M002-07** — Reinstalar no iOS pede login (PM3). **Não verificado.** Adiado por decisão do usuário em 28/12/2026, porque não foi testado no iPhone. O número não é reaproveitado.

A RN-M002-04 continua valendo e está implementada, com testes automatizados. O que falta é a prova em iPhone real.

## 9. Pontos confirmados

Sem biometria (DM17). Comportamento de fechar a folha e de sair sem confirmação, no plano aprovado em 27/12/2026.

**Decidido pelo usuário em 28/12/2026:** o CA-M002-07 e a PM3 serão cobrados na [M015](../../../../../prompts/015-release.md#herdado-da-002).
