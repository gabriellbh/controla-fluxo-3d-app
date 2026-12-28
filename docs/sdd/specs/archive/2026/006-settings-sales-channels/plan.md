# 006 — Plano técnico

[Spec](spec.md) · [Tarefas](tasks.md) · Referência: `src/features/settings/` e `src/features/channels/` do repositório web. Nenhum pacote novo.

## 1. Estrutura

```text
lib/features/channels/
  domain/        channel.dart, channel_rules.dart, channel_repository.dart
  data/          channel_dto.dart, channel_datasource.dart, channel_repository_impl.dart
  presentation/  list/, detail/, form/, channel_routes.dart
lib/features/settings/
  domain/        settings.dart, settings_rules.dart, settings_repository.dart
  data/          settings_dto.dart, settings_datasource.dart, settings_repository_impl.dart
  presentation/  overview/, energy/, maintenance/, labor/, production/, settings_area.dart
lib/app/         default_printer_pending.dart
```

**Dependências, em um só sentido:** `settings → channels` (D47) e `printers → settings`, por causa da RF-M006-08. `channels` não conhece as outras duas, e `settings` não importa `printers`.

O item da impressora em "Falta configurar" inverteria esse sentido. Por isso, `SettingsDeps` recebe de `app/` uma função que devolve a pendência pronta:

```dart
typedef PendingLink = ({String title, String action, String location});
// null: nada falta. Falha sai como AppError.
typedef PendingCheck = Future<PendingLink?> Function();
```

`app/default_printer_pending.dart` a implementa com `PrinterRepository` e `PrinterRoutes`.

## 2. Domínio

- `Settings`: `RecordInfo` e as quatro categorias, cada uma com sua entrada: `EnergyInput`, `MaintenanceInput`, `LaborInput`, `ProductionInput`.
- `settings_rules.dart`, porte de `settingsRules.ts`: `budgetPerHour`, `generalMaintenance`, `resolveMaintenance`, `pendingItems` e `suggestTariffDate`. `resolveMaintenance` já é usado no detalhe da impressora, e depois na M008.
- `SettingsRepository`: `get`, `saveEnergy`, `saveMaintenance`, `saveLabor`, `saveProduction`.
- `ChannelSummary`, `Channel`, `ChannelInput`, `ChannelFilters`, `FixedFeeBasis`.
- `channel_rules.dart`, porte de `channelRules.ts`: `percentSum`, `isPercentSumValid`.
- `ChannelRepository`: `list`, `find`, `findDefault`, `counts`, `create`, `update`, `setDefault`, `archive`, `reactivate`, `remove`.
- `PrinterRepository` ganha `findDefault`, que devolve `PrinterSummary?`. A M008 também o usa.

## 3. Consultas

| Uso | Consulta |
| --- | --- |
| Parâmetros | a única linha de `app_settings`: `energy_tariff::text, energy_tariff_updated_on, energy_notes, maintenance_mode, maintenance_cost_per_hour::text, maintenance_monthly_budget::text, maintenance_monthly_hours, labor_cost_per_hour::text, failure_rate_percent::text`, mais `recordColumns` |
| Lista de canais | `id, name, commission_percent::text, tax_percent::text, fixed_fee::text, fixed_fee_basis, target_margin_percent::text, packaging_cost::text, is_configured, is_default, is_archived` |
| Detalhe | o mesmo, mais `notes` e `recordColumns` |
| Canal padrão | colunas da lista, com `is_default = true` |
| Contagens | duas contagens exatas, sem linhas: não arquivados; não arquivados com `is_configured = false` |
| Impressora padrão | colunas da lista da 004, com `is_default = true` |

- Lista com `fetchPage`, `escapeSearch` em `name`, ordem por `name` e desempate por `id`.
- Linha de parâmetros ausente é conta desativada: sai como `notFound`, tratado como na 002.

## 4. Gravação

| Ação | Como |
| --- | --- |
| Categoria | direto, por `id` e `version`, **só** com as colunas dela |
| Criar canal | direto, com `select('id')` |
| Editar, arquivar, reativar | direto, por `id` e `version`. Arquivar envia `is_archived: true, is_default: false` |
| Definir padrão | `set_default_sales_channel(p_id, p_version)` |
| Excluir | direto, por `id` |

- `is_configured` é gerada e não é enviada.
- A forma escolhida é gravada mesmo com taxa zero.
- `23505` vai ao campo Nome no formulário e à mensagem própria ao reativar. `23503` ao excluir é "em uso".
- `RecordChanges`: `settings` publica com o `id` da linha; canal publica `channel` com o `id`, e a troca de padrão publica sem `id`, porque muda dois.

## 5. Telas

**Configurações.** Três cubits independentes, para a falha de um não derrubar o resto (RN-M006-02):

- `RecordDetailCubit<Settings>` para os valores;
- `ChannelOverviewCubit` para o padrão e as contagens, que escuta `channel`;
- `PendingCheckCubit` para o item da impressora, que escuta `printer`.

"Falta configurar" só aparece com item ou erro de verificação. Enquanto uma verificação carrega, nada é mostrado para ela, para o bloco não piscar.

**Formulários de categoria.** `FormLoader`, `RecordFormCubit` e `RecordFormScaffold`, uma rota cada. O `_reload` relê a linha inteira, então o conflito causado por outra categoria também se resolve com "Recarregar".

- **Energia:** `suggestTariffDate` roda a cada mudança da tarifa, até a pessoa escolher ou limpar a data. Como `DateField` recebe o valor de fora, não há o problema de remontagem do web (P16). `last` é hoje em São Paulo. A sugestão recomeça depois de "Recarregar".
- **Manutenção:** `CfSegmented` para o modo. Trocar o modo muda a ordem dos blocos, mas os controladores e o foco são os mesmos. Os campos dos dois modos são sempre validados.
- **`?focus=`:** `tariff`, `costPerHour`, `monthlyBudget`, `monthlyHours`, `commission`. Outro valor é ignorado.

**Canal.** Percentuais em três colunas, que viram uma com fonte ampliada. A soma usa a barra do design: componente novo `CfPercentBar`, em `shared/components/` e na galeria, que recebe texto pronto e a fração de 0 a 1. A forma da taxa usa opções com explicação; se nenhum componente atual servir, `CfOptionCard` entra do mesmo modo.

**Detalhe da impressora.** `PrintersDeps` ganha `SettingsRepository`. O cubit lê os parâmetros junto, tolera a falha (RN-M006-01) e escuta `settings`. No formulário, o texto de ajuda continua o da 004.

**Áreas.** `settingsArea` entra em `appAreas` depois de Impressoras. A rota fixa `channels` e a `new` vêm antes de `:id`.

## 6. Testes

| Prova | Tipo |
| --- | --- |
| Regras das duas features, com os casos de `settingsRules.test.ts` e `channelRules.test.ts`; mappers; só as colunas da categoria enviadas | unitário |
| Cubits: conflito, falha isolada de cada verificação, troca de padrão, sugestão de data | bloc |
| Telas, foco inicial, mensagens da §6 da spec, 360 px com fonte em 200% | widget |
| Leitura e gravação de cada categoria, conflito entre categorias, `is_configured`, soma e forma recusadas, padrão único, em uso | contrato |
| Conferência cruzada com o web, VoiceOver e TalkBack | manual |

Os testes de contrato guardam os parâmetros e o canal padrão e os restauram no fim. Para "em uso", criam uma simulação por `create_simulation` e a removem, como na 004.

## 7. Decisões

Registradas em [`architecture.md`](../../../../project/architecture.md) em 28/12/2026.

| ID | Decisão | Motivo |
| --- | --- | --- |
| DA13 | Pendência que depende de outra feature chega pronta, montada em `app/`. | `printers` já depende de `settings`; o contrário fecharia um ciclo. |
| DA14 | Informação de apoio vinda de outra feature nunca impede a tela de abrir. | O detalhe da impressora funciona sem o valor geral. |

## 8. Riscos

| Risco | Resposta |
| --- | --- |
| Reordenar os campos ao trocar o modo perde o foco ou o digitado | `key` fixa por campo e teste de widget que troca o modo duas vezes. |
| Relógio do aparelho adiantado sugere data futura, e o banco recusa | Sai como `unknown`, com o digitado mantido; a pessoa corrige a data. |
| O banco recusa soma ou forma com `23514`, sem código no contrato | A tela valida antes. Se chegar, é `unknown`. |
| Teste de contrato altera a linha única usada por outros testes | Restaurar no `tearDown` e não rodar esses arquivos em paralelo. |
