# Índice de specs

Catálogo do aplicativo. Leia antes a [constituição](constitution.md) e, se precisar, a [arquitetura](project/architecture.md).

## Ativas, na ordem de implementação

| ID | Nome | Status | Localização | Arquivada em | Observação |
| --- | --- | --- | --- | --- | --- |
| 004 | Impressoras | `planned` | [`specs/active/004-printers/`](specs/active/004-printers/) | — | M004. Depende da 005 |

`planned` quer dizer que plano e tarefas estão escritos. A implementação de cada spec começa só depois da aprovação do usuário.

As próximas, M006 a M015, estão descritas em [`docs/prompts/`](../prompts/README.md#lista-e-ordem) e ainda não foram planejadas.

## Arquivadas

| ID | Nome | Status | Localização | Arquivada em | Observação |
| --- | --- | --- | --- | --- | --- |
| 001 | Fundação e ambientes | `completed` | [`specs/archive/2026/001-foundation/`](specs/archive/2026/001-foundation/) | 28/12/2026 | M001. CA-M001-01 e 04 verificados pelo usuário em Android e iOS; job `ios` do CI ainda não executado |
| 002 | Login e sessão | `completed` | [`specs/archive/2026/002-auth/`](specs/archive/2026/002-auth/) | 28/12/2026 | M002. Testes no aparelho só no Android. CA-M002-07 e PM3 (iOS) adiados para a M015, não verificados |
| 003 | Navegação, interface e padrões comuns | `completed` | [`specs/archive/2026/003-app-shell-ui/`](specs/archive/2026/003-app-shell-ui/) | 28/12/2026 | M003. Teste em aparelho Android e iOS confirmado pelo usuário. CA-M003-01, 03 e 05 se completam na M013, 005 e M008 |
| 005 | Materiais e filamentos | `completed` | [`specs/archive/2026/005-materials/`](specs/archive/2026/005-materials/) | 28/12/2026 | M005. Testes em aparelho e com o web confirmados pelo usuário, sem registro dos aparelhos |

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
