# Contrato com o Supabase

Como o aplicativo lê e grava no banco do sistema web. Retrato das migrations até `20261225145000_report_backup_problems.sql`. **As migrations do repositório web são a fonte**; se este arquivo divergir delas, elas valem.

## Acesso

- O cliente usa só a URL e a chave `sb_publishable_…`. A chave secreta e a conexão do banco nunca entram no aplicativo.
- Todas as tabelas têm RLS e exigem conta ativa (`private.is_active_user()`). `anon` não lê nada.
- Conta desativada continua com sessão válida por um tempo, mas as leituras voltam **vazias**, sem erro. Por isso o perfil é conferido (M002).

## Regras de leitura

- **Decimais:** toda coluna `numeric` é pedida como texto, `unit_cost::text`. Sem isso, chega como número e perde precisão. Colunas que já são `text` nas funções não precisam.
- **Páginas:** 20 itens, contagem exata e `id` como desempate da ordem. Página além do fim responde `416 PGRST103` ou lista vazia.
- **Busca:** `ilike` com `%`, `_` e `\` escapados. O `*` digitado vira `_`. Em produtos, a busca por nome **ou** SKU usa `or` com o termo entre aspas e `"` e `\` escapados.
- **Somas** vêm sempre de função do banco, nunca de lista baixada.
- **Autoria:** `creator:profiles!created_by(name), editor:profiles!updated_by(name)`. Nulo é "Sistema".
- **Período de simulações:** `created_at` a partir do início do dia em São Paulo, com fuso fixo `-03:00`. Vendas usam `sold_on`, que é data sem hora.

## Regras de gravação

- Decimais são enviados como **texto**, inclusive dentro de `jsonb`.
- Texto vai sem espaços nas pontas; vazio vai como `null`. O banco recusa o contrário.
- `id`, versão, datas e autoria são do banco. O que o aplicativo enviar é ignorado.
- Toda alteração direta filtra por `id` **e** `version` e pede `select('id')`. Zero linhas: consultar o `id` de novo. Existe, é conflito; não existe, foi excluído.
- Funções de gravação devolvem o `id`, e a tela relê o registro. Parâmetro omitido significa campo vazio, e não "manter".
- Colunas geradas não são enviadas: `is_complete`, `is_configured`, `cost_per_gram` (em rolos), `search_text` e `sales.number`.

## Tabelas e gravação

| Tabela | Como grava | Observação |
| --- | --- | --- |
| `profiles` | não grava | Só leitura de `id` e `name`. |
| `material_types` | direto | A data do custo padrão é do banco. |
| `filament_rolls` | direto | Lista de opções: só não arquivados. |
| `printers`, `printer_material_powers` | `create_printer`, `update_printer`, `set_default_printer`; arquivar e excluir, direto | `p_material_powers`: lista de `{ material_type_id, power_w }`. |
| `app_settings` | direto, só alteração | Uma única linha, sempre existente. |
| `sales_channels` | direto; `set_default_sales_channel` | |
| `simulations`, `simulation_materials` | `create_simulation(p_simulation, p_materials)`, `update_simulation(p_id, p_version, …)`; situação e exclusão, direto | Materiais só mudam pela função. |
| `product_categories` | direto | Excluir deixa os produtos sem categoria. |
| `products`, `product_materials` | `create_product(p_product, p_materials)`, `create_product_from_simulation(p_simulation_id, p_version, p_product)`, `update_product(p_id, p_version, p_product, p_materials)`, `recalculate_product(…)`, `set_product_cost(p_id, p_version, p_unit_cost)`; ativar, inativar e excluir, direto | |
| `product_cost_history` | não grava | Escrita por trigger. |
| `sales`, `sale_items` | `create_sale(p_sale, p_items)`, `update_sale(p_id, p_version, p_sale, p_items)`; concluir, cancelar e excluir, direto | De 1 a 100 itens. |

As chaves dos `jsonb` são os nomes das colunas. A lista completa, com limites e `check`, está nas migrations; o mapeamento de referência, em `src/features/*/data/*Mapper.ts` do web.

**O que o banco confere e o aplicativo precisa respeitar:**

- Simulação e produto: a soma dos componentes é o custo total; custo unitário × peças é o total; sugerido ≥ mínimo; `rules_version` é a versão das fórmulas.
- Venda: recebido, lucro e a soma dos itens fecham em centavos com os totais; a situação só avança; concluída não tem data futura nem pode ser excluída.
- Comissão + imposto (+ margem) < 100%. Taxa fixa maior que zero exige a forma de cobrança.
- `adjusted_fields` aceita só: `average_power`, `packaging`, `failure_rate`, `commission`, `tax`, `fixed_fee`, `fixed_fee_basis`, `margin`.

| Coluna | Valores |
| --- | --- |
| `simulations.status` | `under_review`, `approved` |
| `sales.status` | `pending`, `completed`, `cancelled` |
| `fixed_fee_basis` | `per_unit`, `per_order` |
| `price_mode` | `margin`, `markup` |
| `maintenance_mode` | `direct`, `budget` |
| `maintenance_source` | `printer`, `general` |
| `products.cost_origin` | `simulation`, `manual`, `recalculation` |

## Funções de leitura

| Função | Uso |
| --- | --- |
| `dashboard_sales`, `dashboard_simulations`, `dashboard_products`, `dashboard_top_products` | M012 |
| `sales_totals(p_from, p_to, p_channel, p_product, p_status)` | Totais da lista de vendas |
| `product_sales_summary(p_product)` | Resumo no detalhe do produto |
| `report_summary`, `report_timeline` (`p_group`: `day`, `week`, `month`), `report_products`, `report_channels`, `report_prices`, `report_unpriced`, `report_sold_items` | M013. Filtros: `p_from`, `p_to`, `p_channel`, `p_product`, `p_category`, `p_uncategorized` |
| `begin_backup_export`, `read_backup_part`, `finish_backup_export`, `discard_backup` | M014 |

Em `report_products`, `report_channels`, `report_prices` e `report_sold_items`, os valores são `numeric`: pedir com `::text`. A coluna que ordena precisa estar no `select`.

## Fotos

Bucket privado `product-photos`, só `image/jpeg`, até 2 MB.

- Caminhos: `<photo_id>/full.jpg` (lado maior até 1.200 px) e `<photo_id>/thumb.jpg` (até 160 px), com o `photo_id` em UUID minúsculo.
- JPG com qualidade próxima de 85%, fundo branco no lugar de transparência, orientação corrigida e **sem metadados**: a foto da câmera pode levar a localização.
- Enviar com `cacheControl: '0'`. Nunca sobrescrever: cada envio tem `id` novo.
- Ordem: enviar as duas, gravar o produto, apagar a antiga. Se falhar, apagar as novas.
- Baixar com a sessão. Não gerar link assinado (D66).

## Erros

| Origem | Código | Significado | Mensagem |
| --- | --- | --- | --- |
| Função | `CF001` | conflito | Outra pessoa alterou este registro. |
| Função | `CF002` | não existe | Registro não encontrado. |
| Banco | `23505` | duplicado | Já existe um registro com estes dados. |
| Banco | `23503` ao excluir | em uso | O registro está em uso e não pode ser alterado. |
| Banco | `23503` ao gravar | referência ausente | Um item escolhido não existe mais. |
| Banco | `42501` | sem permissão | Você não tem permissão para esta ação. |
| API | `PGRST301`, `PGRST303` | sessão expirada | Sua sessão expirou. Entre novamente. |
| API | `PGRST202`, `PGRST205`, `42P01` | banco desatualizado | Ver RF-M001-10. |
| Auth | `invalid_credentials`, `user_banned`, `email_not_confirmed` | login recusado | E-mail ou senha inválidos |
| Auth | `current_password_invalid`, `current_password_required` | senha atual errada | A senha atual está incorreta. |
| Auth | `weak_password`, `same_password`, `over_request_rate_limit` ou `429` | | As mesmas do web. |
| Auth | `session_expired`, `session_not_found`, `refresh_token_not_found`, `refresh_token_already_used` | sessão expirada | Sua sessão expirou. Entre novamente. |
| Storage | `EntityTooLarge`, `InvalidMimeType`, `NoSuchKey`, `AccessDenied` | | As mesmas do web. |
| Rede | sem resposta, tempo esgotado, `5xx`, ao ler | indisponível | Não foi possível conectar ao banco de dados. |
| Rede | conexão perdida ou tempo esgotado depois de enviar uma **gravação** | resultado desconhecido | Ver RN-M001-04. |

O texto original do erro nunca aparece na tela. A referência é `src/core/errors/errorMapper.ts` do web. `PGRST202` não é tratado lá: é acréscimo do aplicativo.

## Compatibilidade

O aplicativo e o banco são atualizados em momentos diferentes, e versões antigas do aplicativo continuam instaladas.

- O aplicativo ignora colunas e valores que não conhece na leitura, sem quebrar a tela.
- Mudança no banco que remova ou renomeie coluna, função ou parâmetro usado aqui precisa manter o antigo por um período. Antes de aplicá-la, o web confere este arquivo.
- Mudança de fórmula aumenta `PRICING_RULES_VERSION` no web e exige versão nova do aplicativo (M007).
