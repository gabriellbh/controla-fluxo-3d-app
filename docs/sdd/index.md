# Índice de specs

Catálogo do aplicativo. Leia antes a [constituição](constitution.md) e, se precisar, a [arquitetura](project/architecture.md).

## Ativas, na ordem de implementação

| ID | Nome | Status | Localização | Arquivada em | Observação |
| --- | --- | --- | --- | --- | --- |
| 001 | Fundação e ambientes | `in_validation` | [`specs/active/001-foundation/`](specs/active/001-foundation/) | — | M001. Falta verificar em aparelho físico e rodar o GitHub Actions |
| 002 | Login e sessão | `planned` | [`specs/active/002-auth/`](specs/active/002-auth/) | — | M002. Depende da 001 |
| 003 | Navegação, interface e padrões comuns | `planned` | [`specs/active/003-app-shell-ui/`](specs/active/003-app-shell-ui/) | — | M003. Depende da 002 |
| 005 | Materiais e filamentos | `planned` | [`specs/active/005-materials/`](specs/active/005-materials/) | — | M005. Depende da 003 |
| 004 | Impressoras | `planned` | [`specs/active/004-printers/`](specs/active/004-printers/) | — | M004. Depende da 005 |

`planned` quer dizer que plano e tarefas estão escritos. A implementação de cada spec começa só depois da aprovação do usuário.

As próximas, M006 a M015, estão descritas em [`docs/prompts/`](../prompts/README.md#lista-e-ordem) e ainda não foram planejadas.

## Arquivadas

Nenhuma.

## Vocabulário de status

| Status | Significado |
| --- | --- |
| `discovery` | Em levantamento |
| `specified` | Requisitos escritos |
| `planned` | Plano e tarefas prontos para implementar |
| `in_progress` | Em implementação |
| `blocked` | Parada por impedimento |
| `in_validation` | Implementada, em validação ou correção |
| `completed` | Validada e arquivada |
| `cancelled` | Cancelada |
| `superseded` | Substituída; a linha deve citar a substituta |
| `unknown` | Situação não verificada |
