# Plano técnico — 001

## 1. Estrutura

```text
├── Dockerfile, .dockerignore, compose.yaml, .env.example
├── docker/            # Caddyfile, entrypoint.sh
├── cli/src/           # main.ts, commands/, lib/ (env, redact, supabaseCli)
├── config/            # runtimeConfig.ts: schema e geração de /config.js, usado por CLI, Vite e web
├── src/
│   ├── app/           # main.tsx, providers, router, ErrorBoundary
│   ├── core/errors/   # AppError
│   ├── features/connection/{domain,data,presentation}/
│   ├── shared/ui/     # shadcn/ui
│   ├── infrastructure/{config,supabase}/
│   └── styles/
├── supabase/          # config.toml, migrations/, tests/
└── tests/             # e2e/ e docker/
```

`config/` é código puro e não lê o ambiente sozinho. As pastas das demais features nascem nas specs delas.

## 2. Domínio e dados

```ts
type ConnectionStatus = 'connected' | 'unavailable' | 'invalid_key';
interface ConnectionRepository { check(signal: AbortSignal): Promise<ConnectionStatus> }
checkConnection(repository: ConnectionRepository, signal: AbortSignal): Promise<ConnectionStatus>
```

- O datasource faz `GET {SUPABASE_URL}/auth/v1/health` com o cabeçalho `apikey`. Usa `fetch` porque o `supabase-js` não oferece essa consulta.
- 2xx vira `connected`; 401 e 403, `invalid_key`; falha de rede, tempo esgotado e demais respostas, `unavailable`.
- **Limite:** a consulta prova que o projeto responde, não que o Postgres está saudável. Um acesso anônimo ao banco violaria a RN-001-02. As próximas specs tratam falhas de consulta pelo `errorMapper`.
- `infrastructure/supabase/client.ts` exporta um client único, tipado com `Database`.
- `errorMapper` converte erros em `AppError` com `code`: `UNAVAILABLE`, `FORBIDDEN` (`42501`), `DUPLICATE` (`23505`), `IN_USE` (`23503`) e `UNKNOWN`. A mensagem original não vai para a tela.

Não há DTO nem mapper de tabela, pois a spec não cria tabelas.

## 3. Apresentação

- **Rota:** `*` leva à `ConnectionPage`, em lazy loading. Sem guard, pois o login é da 002.
- **Query:** `connectionKeys.status()`, com `staleTime: 0` e `retry: false`. Não há mutation, invalidação nem cache otimista.
- **Componentes:** `Button`, `Card`, `Alert` e `Skeleton` do shadcn/ui.
- O estado usa `role="status"`; o erro, `role="alert"`.
- **Erros:** ErrorBoundary global e por rota. Configuração inválida é tratada antes de criar o client.

## 4. Configuração em tempo de execução

1. `entrypoint.sh web` executa o validador em Node.
2. O validador confere as duas variáveis públicas e grava `config.js` em diretório temporário.
3. O arquivo contém `window.__APP_CONFIG__ = {...}`, serializado com escape de `<`, U+2028 e U+2029.
4. O entrypoint executa o Caddy com `exec`, para que ele receba os sinais de parada.
5. `index.html` carrega `/config.js` antes da aplicação, que valida o objeto com Zod.

Em desenvolvimento, um plugin do Vite serve o mesmo `/config.js`, lendo **só** `.env.development.local`. Assim o `.env` de produção não é usado por engano (RN-001-05).

## 5. Docker

**Imagem**

- Etapa de build: instala dependências, gera o web e empacota o CLI em um arquivo.
- Etapa final: Node slim, binários do Caddy e da Supabase CLI, arquivos gerados e `supabase/migrations`.
- Os binários são escolhidos por `TARGETARCH`, com versão fixada e checksum conferido.
- Usuário sem privilégios. Nenhum segredo em `ARG` ou `ENV`.
- `.dockerignore` exclui `.env*`, exceto `.env.example`, além de `.git` e `node_modules`.

**Caddy**

- `/healthz` responde 200 sem consultar o Supabase.
- `/config.js` e `index.html` usam `no-store`; os arquivos com hash, cache longo.
- Rota desconhecida devolve `index.html`. Arquivo ausente em `/assets/` devolve 404.
- Cabeçalhos: `nosniff`, `Referrer-Policy`, `frame-ancestors 'none'` e CSP com `connect-src` limitado à URL do Supabase.

**Compose**

- `web`: recebe só URL e chave pública; `${WEB_PORT:-8080}:8080`; `restart: unless-stopped`; healthcheck em `/healthz`.
- `cli`: mesma imagem, perfil `cli`, recebe as variáveis do CLI e não publica porta.
- As variáveis usam `${VAR:-}` para que a mensagem de erro venha da aplicação e nomeie a variável.
- Trocar o `.env` exige `docker compose up -d`; `restart` não relê variáveis.

## 6. CLI

| Comando | Comportamento |
| --- | --- |
| `help` | Lista comandos e exemplos. |
| `db migrate` | Aplica as pendências e informa o resultado. |
| `db migrate --dry-run` | Lista as pendências sem aplicar. |
| `doctor` | Confere variáveis, conexão com Auth e banco, cadastro público e login anônimo. |

- `db migrate` executa `supabase db push` com `--yes`, sem `--include-seed`. A sintaxe de conexão depende da versão fixada (P3).
- O processo é iniciado sem shell. A saída passa por um filtro que remove a URL do banco, a senha (também na forma codificada) e chaves `sb_secret_`.
- A URL completa vira argumento do processo filho, visível só dentro do container temporário. É um risco aceito; se a versão fixada aceitar a senha por variável, prefira essa forma.
- Códigos de saída: `0` sucesso, `1` falha de execução ou diagnóstico reprovado, `2` uso ou configuração inválida.
- `doctor` lê `disable_signup` e `external.anonymous_users` em `/auth/v1/settings`. Se a resposta não trouxer os campos, o resultado é "não verificado" e o comando falha; nunca presume que está seguro (P1).

## 7. Banco

**Tabelas, views, funções e buckets de negócio:** nenhum.

**Migration `<timestamp>_harden_default_privileges.sql`:**

- revoga de `anon` os acessos existentes a tabelas, sequences e funções de `public`;
- altera os privilégios padrão do role `postgres` em `public`: tabelas, sequences e funções novas não são liberadas para `anon` nem `authenticated`;
- revoga globalmente o `execute` padrão de `public` em funções novas do role `postgres`. Uma revogação restrita ao schema não anula esse padrão global do Postgres.

`service_role` não é alterado. Depois disso, cada spec concede a `authenticated` só o necessário.

| Role | Objetos novos em `public` |
| --- | --- |
| `anon` | Nenhum acesso |
| `authenticated` | Nenhum até haver `grant` e policy |

**Proteção permanente em pgTAP**, que falha se houver:

- tabela em `public` sem RLS;
- privilégio de `anon` em tabela, view, sequence ou função de `public`;
- view sem `security_invoker`;
- bucket público ou policy de Storage que alcance `anon` ou `public`.

O teste cria objetos inseguros dentro da transação para provar que cada regra os detecta e desfaz tudo ao final.

**Dados iniciais (RF-001-16):** `insert` na migration que cria a tabela. O histórico da Supabase CLI impede a segunda execução. Um teste com migrations de exemplo edita um registro, exclui outro, repete o comando e confere que nada voltou.

**Falha parcial (RF-001-15):** um teste aplica uma migration com um comando válido seguido de um inválido e confere que não restou objeto nem registro no histórico. Se a CLI não garantir isso (P2), as migrations passam a ter transação explícita, comprovada pelo mesmo teste.

## 8. Testes

| Tipo | Cobertura |
| --- | --- |
| Unitário | Schema e escape da configuração, `errorMapper`, use case, filtro de segredos e comandos do CLI |
| Integração | Estados da tela com MSW e nova tentativa |
| Banco | Privilégios e proteção permanente |
| Docker | Saúde, rotas, variáveis, segredos, troca de projeto, migrations e recriação |
| E2E | Tela abre, erro e recuperação, `/products` direto |

Os testes de Docker e banco usam o Supabase local. A troca de projeto é automatizada com dois servidores simulados; a conferência com dois projetos reais é manual, no aceite. Os segredos dos testes são fictícios.

A chave gerada pelo Supabase local deve ter o formato `sb_publishable_`. Se a versão fixada gerar o formato antigo, registre o desvio antes de flexibilizar a validação.

## 9. Riscos

- **Supabase CLI v3:** opções mudaram recentemente. Mitigação: versão fixada e teste do comando real.
- **Revogar `execute` padrão:** pode afetar extensões criadas por `postgres`, inclusive o pgTAP. Mitigação: conceder só o necessário na transação do teste.
- **CSP:** pode bloquear recursos de specs futuras, como fotos. Cada spec ajusta a política quando precisar.
- **Rede local:** o container alcança o Supabase local por `host.docker.internal`; no Linux, o teste adiciona `host-gateway`.
- **Projeto hospedado:** CA-001-01, CA-001-02 e P1 dependem de o usuário criar os projetos e preencher o `.env`. As chaves não devem ser enviadas na conversa.

## 10. Referências

- [Supabase CLI](https://supabase.com/docs/reference/cli/supabase-db-push)
- [Conexão com o Postgres](https://supabase.com/docs/guides/database/connecting-to-postgres)
- [Exposição de tabelas novas](https://supabase.com/changelog/45329-breaking-change-tables-not-exposed-to-data-and-graphql-api-automatically)
- [Preços e limites](https://supabase.com/pricing)
