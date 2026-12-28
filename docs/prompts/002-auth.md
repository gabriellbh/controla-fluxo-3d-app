# M002 — Login e sessão

**Depende de:** M001. **Web:** 002. **Decisões:** DM10.

## Objetivo

Permitir que as contas do sistema web usem o aplicativo, com a sessão protegida no aparelho.

## Escopo

**Inclui:** login, sessão, saída e troca da própria senha.

**Não inclui:** cadastro, recuperação de senha, biometria e administração de contas, que continua no CLI do web.

## Regras do web que valem

RN-002-01 a RN-002-05, RN-002-08 e a RF-002-07.

## Requisitos funcionais

- **RF-M002-01** — A tela de login tem e-mail, senha com mostrar e ocultar, Entrar e "Esqueceu a senha? Fale com o administrador". Aceita o preenchimento dos gerenciadores de senha.
- **RF-M002-02** — Depois do login, conferir o perfil. Sem perfil ativo, encerrar a sessão e mostrar o mesmo erro genérico (RN-002-05).
- **RF-M002-03** — Manter a sessão entre aberturas e renová-la enquanto válida. Ao abrir, não mostrar dados nem piscar o login antes de saber se há sessão.
- **RF-M002-04** — Conferir o perfil ao abrir e ao voltar do segundo plano. Se a conta foi desativada, sair e mostrar "Seu acesso foi encerrado".
- **RF-M002-05** — Em "Mais", mostrar nome e e-mail, trocar a senha e sair. Aqui a tela nasce só com a conta; a M003 acrescenta as áreas. Sair só pede confirmação se houver rascunho ou formulário alterado.
- **RF-M002-06** — Trocar a senha exige a atual, a nova e a confirmação, com as mesmas regras e mensagens do web: mínimo de 10 caracteres e máximo de 72 bytes.
- **RF-M002-07** — Se a sessão expirar com um formulário aberto, pedir a senha sobre a tela e manter o que foi digitado. Entrar com outra conta descarta o conteúdo, com aviso. Fechar a folha mantém o formulário aberto, sem salvar; a próxima operação volta a pedi-la. Sem formulário aberto, a sessão expirada leva ao login, com aviso.
- **RF-M002-08** — Sair encerra só a sessão deste aparelho e funciona sem rede.

## Regras

- **RN-M002-01** — A sessão fica no armazenamento seguro do sistema, fora do backup do aparelho. Nunca em preferências comuns.
- **RN-M002-02** — Falha de rede ao conferir o perfil **não** encerra a sessão. Só a resposta do banco sem o perfil encerra.
- **RN-M002-03** — Sair ou perder o acesso apaga dados em memória, imagens em cache e arquivos temporários. Rascunhos seguem a RN-M003-06.
- **RN-M002-04** — Primeira abertura após instalar não reaproveita sessão antiga que o iOS tenha mantido.
- **RN-M002-05** — A imagem do aplicativo na troca de tarefas não é ocultada na primeira versão.

## Critérios de aceite

- **CA-M002-01** — Uma conta criada pelo CLI entra no aplicativo e no web ao mesmo tempo.
- **CA-M002-02** — Senha errada, conta inexistente e conta desativada mostram a mesma mensagem.
- **CA-M002-03** — Após `user disable`, voltar ao aplicativo leva ao login com o aviso.
- **CA-M002-04** — Fechar e reabrir em modo avião mantém a sessão e mostra o aviso de conexão, não o login.
- **CA-M002-05** — A troca de senha com a atual errada é recusada; com a certa, a nova funciona nos dois sistemas (PM2).
- **CA-M002-06** — Depois de sair, nenhuma tela anterior é acessível, e entrar com outra conta não mostra dado da primeira.
- **CA-M002-07** — Reinstalar no iOS pede login (PM3).

## Pontos confirmados em 27/12/2026

- Sem bloqueio por biometria na primeira versão (DM17).
