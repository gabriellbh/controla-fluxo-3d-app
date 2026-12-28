# 001 — Fundação, Docker e Supabase Cloud

**Status:** `completed` · **Arquivada em:** 23/12/2026 · **Aprovada para implementação em:** 23/12/2026 · **Depende de:** nenhuma · **Entrada:** [`docs/prompts/specs/001-foundation-docker-supabase.md`](../../../../../prompts/specs/001-foundation-docker-supabase.md)

## 1. Objetivo

Ter o projeto web funcionando em uma imagem Docker, conectado a um projeto no Supabase Cloud e pronto para receber as demais specs.

## 2. Escopo

**Inclui:** projeto base, imagem Docker, configuração por ambiente, conexão com o Supabase, evolução do banco, tela provisória de conexão e documentação de instalação.

**Não inclui:** login e comandos de usuário (002), navegação e padrões de tela (003), tabelas de negócio e seus dados iniciais (004 em diante), Supabase self-hosted, escolha de hospedagem e publicação da imagem.

## 3. Pessoas e permissões

| Ação | Administrador da instalação | Visitante com a chave pública |
| --- | --- | --- |
| Abrir a tela de conexão | Sim | Sim |
| Atualizar o banco e rodar o diagnóstico | Sim, pelo CLI | Não |
| Ler ou gravar tabelas e arquivos | Não se aplica à 001 | Não |

O usuário autenticado passa a existir na 002.

## 4. Requisitos funcionais

### Projeto

- **RF-001-01** — Usar React, TypeScript, Vite, Tailwind CSS, shadcn/ui e Lucide Icons.
- **RF-001-02** — Separar interface, regras de negócio, acesso a dados e configuração. As regras financeiras não dependem de tela nem do Supabase.
- **RF-001-03** — Ter comandos para desenvolver, verificar o código, testar e gerar a versão de produção.

### Docker

- **RF-001-04** — Gerar uma única imagem com o sistema web e o CLI.
- **RF-001-05** — Subir o web com um comando do Docker Compose, com porta configurável.
- **RF-001-06** — Executar o CLI pelo Docker, sem Node nem Supabase CLI na máquina.
- **RF-001-07** — Trocar de projeto Supabase alterando variáveis e recriando o container, sem reconstruir a imagem.
- **RF-001-08** — Abrir diretamente qualquer endereço interno, como `/products`, sem 404 do servidor.
- **RF-001-09** — Expor verificação de saúde que indica só se o web está no ar.
- **RF-001-10** — Funcionar em `amd64` e `arm64`.

### Configuração

- **RF-001-11** — Fornecer `.env.example` comentado, sem valores reais. O `.env` não entra no Git nem na imagem.
- **RF-001-12** — Com configuração ausente ou inválida, encerrar informando qual variável corrigir, sem mostrar segredos.

### Banco

- **RF-001-13** — Criar e evoluir a estrutura do banco só por arquivos versionados.
- **RF-001-14** — Aplicar as atualizações pendentes por um comando via Docker, que pode ser repetido sem duplicar nem apagar dados.
- **RF-001-15** — Em falha, informar qual atualização falhou e não deixá-la aplicada pela metade.
- **RF-001-16** — Permitir dados iniciais que sejam criados uma única vez. A 001 entrega e testa o mecanismo; a impressora e os canais são criados pelas specs 004 e 006.

### Documentação e indisponibilidade

- **RF-001-17** — O `README.md` da raiz ensina, em pt-BR: criar o projeto no Supabase, obter as chaves, preencher o `.env`, preparar o banco, subir, atualizar e fazer backup. A criação do primeiro login é completada pela 002.
- **RF-001-18** — Se o Supabase não responder, exibir "Não foi possível conectar ao banco de dados", com "Tentar novamente" e a orientação de verificar se o projeto está pausado.
- **RF-001-19** — Documentar como restaurar um projeto pausado e a alternativa do plano pago.
- **RF-001-20** — Oferecer um diagnóstico pelo CLI que confira a configuração, a conexão e se o cadastro público e o login anônimo estão desativados. *(Incluído no planejamento para tornar a RN-001-03 verificável.)*

## 5. Requisitos não funcionais

- **RNF-001-01** — A tela de conexão atende WCAG AA, funciona por teclado e anuncia mudanças de estado a leitores de tela.
- **RNF-001-02** — A tela funciona a partir de 360 px de largura.
- **RNF-001-03** — Os processos do container rodam sem usuário root.
- **RNF-001-04** — A verificação de conexão desiste após 10 segundos.

## 6. Regras

- **RN-001-01** — A chave secreta e a conexão do banco nunca chegam ao navegador, ao serviço web, aos logs ou às camadas da imagem.
- **RN-001-02** — Tabelas e arquivos são inacessíveis sem login. A chave pública sozinha não lê nem grava dados.
- **RN-001-03** — Cadastro público e login anônimo ficam desativados no Supabase.
- **RN-001-04** — Os dados ficam no Supabase; recriar o container não causa perda.
- **RN-001-05** — Desenvolvimento e testes não usam o banco de produção.

### Validação das variáveis

| Variável | Usada por | Sensível | Regra |
| --- | --- | --- | --- |
| `SUPABASE_URL` | `web`, `cli` | Não | URL `https`, sem caminho. `http` só para endereço local. |
| `SUPABASE_PUBLISHABLE_KEY` | `web`, `cli` | Não | Começa com `sb_publishable_`. Chave `sb_secret_` é recusada com aviso próprio. |
| `SUPABASE_SECRET_KEY` | `cli` | **Sim** | Começa com `sb_secret_`. Fica reservada para a 002. |
| `SUPABASE_DB_URL` | `cli` | **Sim** | URL `postgres://` ou `postgresql://`; a porta 6543 é recusada. |
| `WEB_PORT` | Compose | Não | Porta de 1 a 65535; padrão `8080`. |

Cada comando exige só as variáveis que usa.

## 7. Tela provisória de conexão

Aparece em qualquer endereço até a 003 criar a navegação.

| Estado | Conteúdo |
| --- | --- |
| Carregando | Skeleton e "Verificando conexão…" |
| Sucesso | "Conectado ao Supabase" |
| Indisponível | Mensagem do RF-001-18 e botão "Tentar novamente" |
| Chave recusada | "A chave pública do Supabase foi recusada", com orientação de conferir `SUPABASE_PUBLISHABLE_KEY` |
| Configuração inválida | "Configuração inválida" e o nome da variável, sem o valor |

Não há estado vazio, formulário, listagem nem ação destrutiva nesta spec.

## 8. Critérios de aceite

- **CA-001-01** — Em máquina só com Docker, seguindo o README e com um projeto Supabase novo, o sistema abre no navegador.
- **CA-001-02** — A mesma imagem conecta em dois projetos Supabase apenas trocando variáveis.
- **CA-001-03** — Uma busca pelos segredos nos arquivos entregues ao navegador, no ambiente do `web`, nos logs e nas camadas da imagem não encontra nada.
- **CA-001-04** — Executar duas vezes a atualização do banco mantém os mesmos dados.
- **CA-001-05** — Ler ou gravar em qualquer tabela só com a chave pública é negado.
- **CA-001-06** — Recriar o container preserva todos os registros.
- **CA-001-07** — Remover uma variável obrigatória gera mensagem com o nome dela.
- **CA-001-08** — Uma atualização com erro no meio não deixa mudança no banco e é identificada na mensagem.
- **CA-001-09** — `/products` abre diretamente, e a saúde do container continua positiva com o Supabase fora do ar.
- **CA-001-10** — A imagem é gerada para `amd64` e `arm64`.
- **CA-001-11** — Com o Supabase indisponível, a tela mostra o erro e se recupera em "Tentar novamente".
- **CA-001-12** — O diagnóstico falha quando o cadastro público ou o login anônimo está ativo.

## 9. Pontos confirmados

- Testes de banco usam Supabase local via Docker, só no desenvolvimento.
- A entrega é para `localhost`; HTTPS por proxy fica documentado.
- A pausa do plano gratuito é aceita, com restauração manual.
- A imagem é gerada localmente, sem publicação.

Pendências técnicas P1 a P3: ver [`architecture.md`](../../../../project/architecture.md#pendências).
