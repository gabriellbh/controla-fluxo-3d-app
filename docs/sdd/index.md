# Índice de specs

Catálogo do aplicativo. Leia antes a [constituição](constitution.md) e, se precisar, a [arquitetura](project/architecture.md).

## Ativas, na ordem de implementação

| ID | Nome | Status | Localização | Arquivada em | Observação |
| --- | --- | --- | --- | --- | --- |
| 009 | Histórico e comparação de simulações | `in_validation` | [`specs/active/009-simulation-history/`](specs/active/009-simulation-history/) | — | M009. Aprovada em 28/12/2026. Implementada em 29/12/2026 sobre a branch da 008, a pedido; falta a verificação em aparelho e com o web. Arquivamento recusado em 29/12/2026: CA-M009-01, 05, 06, 07 e 17 abertos; 008 ainda não concluída (arquivada depois, em 29/12/2026) |
| 010 | Catálogo de produtos | `planned` | [`specs/active/010-products/`](specs/active/010-products/) | — | M010. Aprovada em 28/12/2026. Só começa com a 009 concluída; a T001 (protótipo da foto) pode ser adiantada |

As próximas, M011 a M015, estão descritas em [`docs/prompts/`](../prompts/README.md#lista-e-ordem) e ainda não foram planejadas.

## Arquivadas

| ID | Nome | Status | Localização | Arquivada em | Observação |
| --- | --- | --- | --- | --- | --- |
| 001 | Fundação e ambientes | `completed` | [`specs/archive/2026/001-foundation/`](specs/archive/2026/001-foundation/) | 28/12/2026 | M001. CA-M001-01 e 04 verificados pelo usuário em Android e iOS; job `ios` do CI ainda não executado |
| 002 | Login e sessão | `completed` | [`specs/archive/2026/002-auth/`](specs/archive/2026/002-auth/) | 28/12/2026 | M002. Testes no aparelho só no Android. CA-M002-07 e PM3 (iOS) adiados para a M015, não verificados |
| 003 | Navegação, interface e padrões comuns | `completed` | [`specs/archive/2026/003-app-shell-ui/`](specs/archive/2026/003-app-shell-ui/) | 28/12/2026 | M003. Teste em aparelho Android e iOS confirmado pelo usuário. CA-M003-01, 03 e 05 se completam na M013, 005 e M008 |
| 004 | Impressoras | `completed` | [`specs/archive/2026/004-printers/`](specs/archive/2026/004-printers/) | 28/12/2026 | M004. Testes em aparelho e com o web confirmados pelo usuário, sem registro dos aparelhos |
| 005 | Materiais e filamentos | `completed` | [`specs/archive/2026/005-materials/`](specs/archive/2026/005-materials/) | 28/12/2026 | M005. Testes em aparelho e com o web confirmados pelo usuário, sem registro dos aparelhos |
| 006 | Configurações e canais de venda | `completed` | [`specs/archive/2026/006-settings-sales-channels/`](specs/archive/2026/006-settings-sales-channels/) | 28/12/2026 | M006. Testes em aparelho e com o web confirmados pelo usuário, sem registro dos aparelhos. CA-M006-06 se completa na M008 |
| 007 | Motor de cálculo em Dart | `completed` | [`specs/archive/2026/007-pricing-engine/`](specs/archive/2026/007-pricing-engine/) | 29/12/2026 | M007. Vetores verdes. CA-M007-05 medido só no Android (POCO X8 Pro). Gerador de vetores sem commit no web |
| 008 | Nova simulação e resultado | `completed` | [`specs/archive/2026/008-simulation/`](specs/archive/2026/008-simulation/) | 29/12/2026 | M008. Testes em aparelho, com o web e com leitor de tela confirmados pelo usuário, sem registro dos aparelhos. Um teste de contrato de rolos falhou uma vez em execução paralela |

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
