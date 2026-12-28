# 001 — Fundação e ambientes

**Status:** `planned` · **Depende de:** nenhuma · **Entrada:** [M001](../../../../../prompts/001-foundation.md) · **Web:** 001

## 1. Objetivo

Ter o aplicativo rodando em iOS e Android, conectado ao Supabase do sistema web, com a base que as demais specs usam.

## 2. Escopo

**Inclui:** projeto, dois ambientes, cliente Supabase, erros, decimais, paginação, tela de conexão, testes e GitHub Actions.

**Não inclui:** login (002), tema e componentes do design (003), telas de negócio, assinatura e envio às lojas (M015), mudança no banco.

**Quem usa:** nesta etapa, só quem desenvolve. Não há dado de negócio na tela.

## 3. Requisitos funcionais

### Projeto

- **RF-M001-01** — Projeto Flutter com a estrutura da constituição, para Android 8.0 e iOS 15 ou mais novos.
- **RF-M001-02** — Um comando para formatar, um para analisar, um para testar e um para gerar código. Aviso na análise conta como falha.
- **RF-M001-03** — Formato, análise, código gerado e testes conferidos no GitHub Actions a cada envio.

### Ambientes

- **RF-M001-04** — Desenvolvimento e produção com nome, ícone e identificador distintos (`br.com.controle3d.dev` e `br.com.controle3d`), instaláveis lado a lado.
- **RF-M001-05** — URL e chave pública vêm de um arquivo fora do Git. Há um exemplo comentado, sem valores reais.
- **RF-M001-06** — O build para se faltar valor ou se a chave não começar com `sb_publishable_`, dizendo o que corrigir. Se um pacote assim for gerado mesmo assim, a abertura mostra a falha e não conecta.
- **RF-M001-07** — O desenvolvimento usa o Supabase local do web. Endereço sem HTTPS só é aceito nesse ambiente.

### Base comum

- **RF-M001-08** — Toda falha vira erro próprio, com código e mensagem segura em pt-BR (§5).
- **RF-M001-09** — Sem resposta do Supabase, mostrar a tela de banco fora do ar, com "Tentar novamente".
- **RF-M001-10** — Faltando tabela ou função no banco, bloquear só a área afetada, com a tela de banco desatualizado.
- **RF-M001-11** — Leitura paginada, de 20 itens, e leitura completa, que falha inteira se os dados mudarem no meio (D80).

## 4. Regras

- **RN-M001-01** — Chave secreta e conexão do banco nunca entram no aplicativo, no repositório nem no GitHub Actions.
- **RN-M001-02** — Decimal entra e sai como texto, com a conversão em um só lugar. `double` é proibido para dinheiro, peso, potência e percentual, e um teste acusa o uso. Exceção: medida e posição na tela.
- **RN-M001-03** — Toda requisição tem tempo limite: 15 segundos. Leitura repete até 2 vezes em falha de rede; gravação nunca.
- **RN-M001-04** — Gravação interrompida depois do envio tem resultado **desconhecido**. A tela diz isso e pede para conferir antes de repetir.
- **RN-M001-05** — Log de produção sem dado de negócio, e-mail, token ou corpo de requisição.

## 5. Erros

| Código próprio | Origem | Mensagem |
| --- | --- | --- |
| `unavailable` | sem conexão, tempo esgotado ao ler, `5xx` | Não foi possível conectar ao banco de dados. |
| `unknownResult` | gravação enviada sem resposta, `502` ou `504` ao gravar | Não sabemos se foi salvo. Confira antes de tentar de novo. |
| `outdatedDatabase` | `PGRST202`, `PGRST205`, `42P01` | O banco de dados precisa ser atualizado. Fale com o administrador. |
| `conflict` | `CF001` | Outra pessoa alterou este registro. |
| `notFound` | `CF002`, `NoSuchKey` | Registro não encontrado. |
| `duplicate` | `23505`, `KeyAlreadyExists` | Já existe um registro com estes dados. |
| `inUse` | `23503` ao excluir | O registro está em uso e não pode ser alterado. |
| `missingReference` | `23503` ao gravar | Um item escolhido não existe mais. |
| `forbidden` | `42501`, `AccessDenied` | Você não tem permissão para esta ação. |
| `sessionExpired` | `PGRST301`, `PGRST303`, `session_expired`, `session_not_found`, `refresh_token_not_found`, `refresh_token_already_used`, sessão ausente | Sua sessão expirou. Entre novamente. |
| `invalidCredentials` | `invalid_credentials`, `user_banned`, `email_not_confirmed` | E-mail ou senha inválidos |
| `wrongCurrentPassword` | `current_password_invalid`, `current_password_required` | A senha atual está incorreta. |
| `weakPassword` | `weak_password` | A senha é fraca demais. Use uma senha mais longa. |
| `samePassword` | `same_password` | A nova senha deve ser diferente da atual. |
| `rateLimited` | `over_request_rate_limit`, `429` | Muitas tentativas. Aguarde alguns minutos e tente de novo. |
| `fileTooLarge` | `EntityTooLarge` | A imagem deve ter até 2 MB. |
| `invalidFileType` | `InvalidMimeType` | Use uma imagem JPG, PNG ou WebP. |
| `dataChanged` | leitura completa interrompida por mudança | Os dados mudaram durante a leitura. Tente novamente. |
| `unknown` | qualquer outro | Ocorreu um erro inesperado. |

`CF003` e `CF004` são da importação de backup, que o aplicativo não faz (DM11). Os códigos do Storage são conferidos na M010 (PM5).

## 6. Telas e estados

Provisórias no visual: o tema chega na 003. Os textos são os do design.

| Situação | Conteúdo |
| --- | --- |
| Verificando | "Controla Fluxo 3D" e andamento |
| Conectado | "Conectado", o ambiente e, no desenvolvimento, o endereço do servidor |
| [Banco fora do ar](../../../../../design-controla-fluxo-3d/telas/7-acesso-e-estados/BancoIndisponivel.png) | "Não foi possível conectar ao banco de dados"; "Se continuar, peça ao administrador para verificar se o projeto do Supabase está pausado."; "Tentar novamente" |
| [Banco desatualizado](../../../../../design-controla-fluxo-3d/telas/7-acesso-e-estados/AtualizarBanco.png) | "O banco de dados precisa ser atualizado"; "Fale com o administrador. As outras áreas do aplicativo continuam funcionando."; "Tentar novamente" e "Voltar" |
| Configuração inválida | "Este aplicativo foi gerado com a configuração errada." e o nome do valor, sem mostrar o conteúdo |

## 7. Critérios de aceite

- **CA-M001-01** — Clonar, preencher o arquivo de ambiente e executar um comando abre o aplicativo nos dois sistemas.
- **CA-M001-02** — `10.202105` e um valor com mais dígitos do que o `double` suporta são lidos e regravados idênticos, por tabela e por função (PM1).
- **CA-M001-03** — A busca por chave secreta no pacote gerado não encontra nada, e usar uma no arquivo de ambiente é recusado.
- **CA-M001-04** — Com o Supabase parado, o aplicativo abre, informa e volta a funcionar com "Tentar novamente".
- **CA-M001-05** — Cada linha da §5 tem teste, e nenhum texto original chega à tela.

## 8. Pontos confirmados

Identificador (DM15) e GitHub Actions (DM16), em 27/12/2026. Não há pendência de requisito.
