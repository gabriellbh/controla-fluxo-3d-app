# controla-fluxo-3d-app

Antes de mudar qualquer coisa, leia [`docs/sdd/constitution.md`](docs/sdd/constitution.md): é a regra permanente do projeto. Catálogo de specs em [`docs/sdd/index.md`](docs/sdd/index.md); arquitetura em [`docs/sdd/project/architecture.md`](docs/sdd/project/architecture.md).

- Comandos e preparo: [`README.md`](README.md). Antes de concluir, `tool/check.sh`.
- `docs/web/` é cópia só para leitura.
- Nunca use o Supabase de produção em desenvolvimento ou teste. O `.env` do repositório web aponta para o hospedado.
- Grafo do código em `graphify-out/`: consulte com `graphify query` e atualize com `graphify update .`.
