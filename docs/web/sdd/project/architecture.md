# Arquitetura e decisões

Estado em 25/12/2026: spec 001 concluída, testada em projeto hospedado e arquivada. Spec 002 concluída, validada em projeto hospedado e arquivada. Spec 003 concluída, validada localmente e arquivada; não foi testada em projeto hospedado. Spec 004 concluída, validada localmente e arquivada; não foi testada em projeto hospedado. Spec 005 concluída, validada localmente e arquivada; não foi testada em projeto hospedado. Spec 006 concluída, validada localmente e arquivada; não foi testada em projeto hospedado. Spec 007 concluída, validada por testes unitários e arquivada; não altera banco nem telas. Spec 008 concluída, validada localmente e arquivada; não foi testada em projeto hospedado. Spec 009 concluída, validada localmente e arquivada; não foi testada em projeto hospedado. Spec 010 concluída, validada localmente e arquivada; não foi testada em projeto hospedado. Spec 011 concluída, validada localmente e arquivada; não foi testada em projeto hospedado. Spec 012 concluída, validada localmente e arquivada; não foi testada em projeto hospedado. Spec 013 concluída, validada localmente e arquivada; não foi testada em projeto hospedado.

## Visão geral

```text
Navegador ──► web (Caddy: arquivos estáticos + /config.js)
    └───────► Supabase Cloud (Auth, Postgres com RLS, Storage)

Administrador ──► cli (mesma imagem) ──► Supabase Cloud
```

## Decisões de produto

As decisões D1 a D12 estão em [`docs/prompts/specs/README.md`](../../prompts/specs/README.md#decisões-já-tomadas) e continuam vigentes. Não são repetidas aqui para não divergirem.

## Decisões técnicas

| ID | Decisão | Motivo |
| --- | --- | --- |
| D13 | Configuração do web em tempo de execução por `/config.js`, sem `VITE_*`. | A mesma imagem precisa atender projetos Supabase diferentes. |
| D14 | Caddy entrega o web; o CLI roda em Node, na mesma imagem. | Rotas internas e cabeçalhos sem criar servidor próprio. |
| D15 | Migrations aplicadas pela Supabase CLI em versão fixada, dentro da imagem. | Usa o histórico oficial e dispensa instalação na máquina. |
| D16 | Conexão do banco pelo session pooler, porta 5432. | A conexão direta é IPv6 por padrão, e o transaction pooler não mantém estado de sessão. |
| D17 | Desenvolvimento e testes de banco com Supabase local via Docker. | Não toca a produção nem ocupa a segunda vaga gratuita. |
| D18 | Dados iniciais entram nas migrations das specs 004 e 006. | Rodam uma vez; não sobrescrevem edições nem recriam exclusões. |
| D19 | Entrega para `localhost`. HTTPS por proxy é documentado, sem provedor definido. | Hospedagem ainda não escolhida. |
| D20 | Build local pelo Compose, sem publicar a imagem em registro. | Não há necessidade de distribuição por enquanto. |
| D21 | Uso normal do plano gratuito, com restauração manual em caso de pausa. | Evita rotina artificial de atividade. |
| D22 | A conexão usa `supabase db push --remote=<url>` sem a senha na URL; a senha vai por `PGPASSWORD`. Resolve P3. | Sintaxe da CLI 3.8.0; a senha não aparece nos argumentos do processo (verificado). |
| D23 | Cada arquivo de migration é atômico na CLI 3.8.0; as migrations não levam transação explícita. Resolve P2. | Verificado: o arquivo que falha não deixa objeto nem registro no histórico; os anteriores ficam aplicados. |
| D24 | O `doctor` lê `disable_signup` e `external.anonymous_users` em `/auth/v1/settings` com a chave pública. Resolve P1. | Confirmado em projeto hospedado. |
| D25 | A chave errada é detectada em `/auth/v1/health` só no projeto hospedado; o gateway local aceita qualquer chave. Resolve P5. | Confirmado manualmente pelo usuário no hospedado; o local foi verificado nos testes. |
| D26 | Banco não local exige TLS (`PGSSLMODE=require`). | A Supabase CLI cai para texto claro quando o TLS falha. |
| D27 | Acesso aos dados decidido por `private.is_active_user()` em toda policy. | Desativar ou excluir uma conta corta o acesso na operação seguinte, mesmo com sessão aberta. |
| D28 | `profiles` sem FK para `auth.users`; a autoria aponta para `profiles`. | Excluir o login não apaga registros nem o nome do autor. |
| D29 | Contas gravadas só pelo CLI, com compensação em vez de trigger. | Uma falha no meio deixa a conta sem acesso. |
| D30 | Regras de senha valem no CLI, na tela e na configuração do Auth. | O navegador fala direto com o Auth. |
| D31 | Autoria, datas e versão definidas pelo trigger `private.track_record`; valores do navegador são ignorados. | O banco é a fronteira de segurança; a tela não é confiável para dizer quem alterou. |
| D32 | Edição simultânea detectada por `version` inteira. | Comparar datas depende de precisão e formato; o inteiro não. |
| D33 | `created_by` e `updated_by` aceitam nulo, exibido como "Sistema". Altera o padrão da 002. | Registros iniciais, criados por migration, não têm autor. |
| D34 | Decimais trafegam como texto; nunca `number`. | O `number` do JavaScript perde precisão. |
| D35 | Mutations com `networkMode: 'always'`, sem repetição automática nem cache otimista. | Sem rede, a gravação falha na hora em vez de ficar pausada, e a tela só confirma o que o banco confirmou. |
| D36 | A CSP não é afrouxada por biblioteca de interface. | A biblioteca se adapta à política, ou é trocada. |
| D37 | Aritmética decimal por `decimal.js`, só em `core/decimalMath.ts`. | Divisão exata sem espalhar a biblioteca. |
| D38 | `material_types` nasce na 004, só com nome; a 005 a estende. Antecipa o RF-005-01. | A potência por tipo precisa de um vínculo real. |
| D39 | Função de gravação devolve só o `id`; a tela relê o registro. | A leitura no mesmo comando veria as linhas filhas antigas. |
| D40 | Regra usada em filtro no servidor pode virar coluna gerada, com teste que a mantém igual ao `domain/`. | Filtro e paginação precisam dela no banco. |
| D41 | O custo padrão é escolhido pelo usuário, com até 6 casas; a data dele é gravada por trigger só quando o valor muda. | A cópia de um rolo não pode perder precisão, e a data não pode depender do navegador. |
| D42 | `features/materials` é a dona dos tipos de material; `printers` a consome, em um só sentido. | Uma só consulta e uma só chave de cache. |
| D43 | `23503` ao gravar vira `MISSING_REFERENCE`, no repositório; ao excluir, continua `IN_USE`. | O mesmo código do banco tem dois significados. |
| D44 | Data digitada em campo nativo, sem biblioteca. | Evita dependência e atrito com a CSP. |
| D45 | O modo de preço inicial das simulações é margem, usando a margem do canal. | A margem já é cadastrada; markup exigiria outro valor inicial. |
| D46 | Parâmetros gerais em uma única linha, criada por migration, sem `insert` nem `delete` para usuários. | A 008 lê tudo de uma vez; o custo é um conflito raro entre categorias. |
| D47 | `features/channels` é separada de `features/settings`, que a consome em um só sentido. | Simulações e vendas usam canais sem depender dos parâmetros. |
| D48 | "Configurado" é coluna gerada pela presença dos cinco valores. | Não há marca que possa divergir dos dados. |
| D49 | Um formulário por rota. | O roteador só mantém um bloqueio de saída por vez. |
| D50 | `features/pricing` tem só `domain/` e recebe os valores já escolhidos. | Simulações, produtos e vendas usam o mesmo cálculo sem depender de cadastros. |
| D51 | Divisões do motor com 40 casas; resíduo limpo em 20 antes de arredondar, comparar ou devolver. O preço é limpo em 12 antes de ir a centavos, porque a divisão por `1 − taxas` amplia o resíduo do custo já limpo. | Dízimas não criam nem escondem um centavo. |
| D52 | O motor devolve resultado ou lista de erros com campo e motivo, sem lançar exceção nem conter texto. | A tela mostra tudo o que falta corrigir e escolhe a mensagem. |
| D53 | Retrato da simulação em colunas, com nomes copiados e valores exatos; as FKs só impedem a exclusão. | Lista, filtros e produtos leem direto, e mudar um cadastro não altera o histórico. |
| D54 | O banco não refaz o cálculo; confere limites e se os componentes somam o total. | A fórmula tem um só lugar (D50). |
| D55 | Simulação salva só aceita mudança de situação, por `grant` de coluna, até a 009. | A imutabilidade não depende da tela. **Substituída pela D59.** |
| D56 | Valor sugerido não entra no formulário; só o ajuste é guardado. | A sugestão acompanha o cadastro sem apagar o digitado. |
| D57 | Cada retrato leva `PRICING_RULES_VERSION`. | Uma fórmula nova não reinterpreta simulações antigas. |
| D58 | Gráfico de custos em SVG próprio. | Uma barra por componente não justifica dependência nem risco com a CSP. |
| D59 | Usuário ativo edita e exclui simulações; a tela edita por `update_simulation`, e os materiais só mudam na transação que gravou a simulação. **Substitui a D55.** | A edição precisa do `grant` nas colunas; a condição por `updated_at` impede trocar os materiais sem regravar a simulação. |
| D60 | Valores salvos são uma camada sobre os cadastros atuais, antes do mesmo cálculo. | Criação, edição e cópia usam uma só regra. |
| D61 | Sem mudança nos dados do cálculo, o resultado e a versão das regras salvos são mantidos. | Corrigir um texto não pode mudar números, nem com fórmula nova. |
| D62 | A comparação lê os `ids` do endereço; a seleção é estado da lista. | A comparação pode ser recarregada e compartilhada. |
| D63 | Produto guarda o retrato em três grupos de colunas: comercial, técnico e composição. | Composição presente sempre explica o custo, garantido por `check`. |
| D64 | Produto criado de simulação é copiado dentro do banco, que também a aprova. | Precisão exata e aprovação só com o produto salvo. |
| D65 | Histórico de custos gravado por trigger `security definer`, sem `insert` para usuários. | Nenhuma mudança de custo escapa do registro. |
| D66 | Foto em bucket privado, baixada com login e exibida como `data:`. | Link assinado abre sem login até expirar; a CSP não muda. |
| D67 | Foto imutável: cada envio tem `id` novo, e a antiga só sai depois da gravação. | Falha nunca deixa o produto sem foto. |
| D68 | `products` depende de `simulations`, nunca o contrário; o roteador preenche os encaixes. | Evita dependência circular. |
| D69 | O cálculo da venda e o rateio ficam em `features/pricing/domain`. | Uma só fonte de contas (D50). |
| D70 | Totais e rateio são gravados em centavos; o banco confere as somas e não refaz as fórmulas. | Relatórios somam sem arredondar de novo, e a soma sempre fecha. |
| D71 | Transições de situação são protegidas por trigger, e a exclusão, por policy. | Valem fora da tela e mantêm a resposta de conflito correta. |
| D72 | O número da venda é `identity`, dado na criação. | Não se repete nem é reutilizado; saltos são aceitos. |
| D73 | `sales` depende de `products`; o roteador preenche o encaixe do detalhe. | Mesma regra da D68. |
| D74 | Vale o retrato mostrado ao salvar, sem conferir a versão do produto. | A pessoa grava o que viu; uma mudança de preço não interrompe a venda. |
| D75 | Indicadores do dashboard vêm de funções de leitura, uma por bloco, que devolvem somas; a divisão fica no `domain/`. | Sem limite de linhas, com falha isolada e uma só aritmética. |
| D76 | `dashboard` depende das outras features, e nenhuma depende dele; as consultas dele são relidas ao abrir. | Nenhuma gravação precisa conhecer o dashboard. |
| D77 | O status de conexão aparece só em caso de problema. | Quando tudo funciona, ele não ajuda quem usa a tela inicial. |
| D78 | Todos os relatórios somam os itens de um só recorte, `private.report_items`. | Filtros definidos uma vez; os totais sempre fecham. |
| D79 | Razões calculadas no banco servem só para ordenar; a tela calcula a partir das somas. | Ordenar com paginação sem criar outra fonte de contas (D40, D50). |
| D80 | A exportação lê em blocos, confere o total e falha inteira se os dados mudarem. | Um arquivo incompleto não pode parecer completo. |
| D81 | CSV gerado no navegador, sem biblioteca, com tabulação contra fórmulas. | O alvo é o Excel, para o qual a OWASP indica a tabulação. |
| D82 | O endereço guarda a opção de período, e não as datas dela. | Um link salvo acompanha o calendário. |
| D83 | Backup e importação passam por partes em tabelas privadas; nenhuma requisição leva o arquivo inteiro. *(014)* | Cabe nos limites de tempo e memória, e nada muda antes da confirmação. |
| D84 | A validação ensaia a importação real no banco e a desfaz. *(014)* | As regras do banco não são reescritas em outro lugar. |
| D85 | A importação suspende por nome só os gatilhos de autoria, datas e versão, dentro da transação. *(014)* | Preserva a origem dos registros sem criar um atalho permanente. |
| D86 | Usuário ativo grava histórico de custos, autoria e número de venda **só** pela importação. Exceção à D31, à D65 e à D72. *(014)* | Restaurar exige repor o histórico; a integridade do arquivo não prova quem o gerou. |
| D87 | A versão restaurada fica acima da maior atual da tabela. *(014)* | Um formulário aberto antes recebe conflito (D32). |
| D88 | Autor ausente vira perfil `deleted`, ou `disabled` se já tiver login. *(014)* | Preserva o nome sem dar acesso (D28). |
| D89 | Tabelas do backup em lista fixa, colunas pelo catálogo, e um teste compara as duas com a versão do arquivo. *(014)* | Coluna nova não fica fora do backup sem ninguém perceber. |
| D90 | Fotos sem produto depois da importação não são apagadas. *(014)* | O backup de segurança ainda pode precisar delas. |
| D91 | No banco, o total das partes de uma importação é limitado a 60 MB de texto `jsonb`; os 50 MB do arquivo são conferidos no navegador. *(014)* | O texto do `jsonb` tem espaços que o arquivo compacto não tem; com 50 MB no banco, um arquivo válido seria recusado. |

## Pendências

| ID | Pendência | Resolver em |
| --- | --- | --- |
| P4 | Escolher hospedagem e domínio. | Antes de publicar fora de `localhost` |
| P6 | Confirmar que redefinir a senha pela API administrativa impede a renovação das sessões antigas. Verificado no local (`refresh_token_not_found`) e no hospedado. **Resolvida.** | — |
| P7 | Confirmar o efeito de `current_password` e os códigos de erro para senha atual errada. Verificado no local: `current_password_invalid`, sem precisar de novo login antes da troca; confirmado no hospedado com a exigência ligada no painel. **Resolvida.** | — |
| P8 | Confirmar que o bloqueio (`ban_duration`) recusa login e renovação. Verificado no local (`user_banned` nos dois) e no hospedado. **Resolvida.** | — |
| P9 | Confirmar que o `sonner` e a gaveta funcionam na imagem com a CSP atual. Verificado na imagem: o `sonner` e o bloqueio de rolagem do Radix (`Dialog` e `DropdownMenu` modais) injetam `<style>`, e a CSP os bloqueia. Ficaram o `Toast` do `radix-ui`, a trava de rolagem por CSS próprio e o menu do usuário não modal. **Resolvida.** | — |
| P10 | Confirmar que `coluna::text` devolve o decimal exato pelo PostgREST, com tipo correto no `supabase-js`. Verificado no local: o texto é exato, inclusive além da precisão do `number`; o tipo lido é `string`; gravar como texto também é exato, mas o tipo gerado pede `number`, e o `data/` converte o tipo. **Resolvida.** | — |
| P11 | Confirmar a resposta do PostgREST a uma página além do fim. Verificado no local: com `count`, offset maior que o total devolve `416 PGRST103`; offset igual ao total, lista vazia. A tela trata as duas formas e consulta o total. O `*` digitado na busca vira `_`, porque o PostgREST o trata como curinga sem escape. **Resolvida.** | — |
| P12 | Definir como a importação preservará datas e autoria com o trigger ativo. Verificado na 004: a restauração manual do README também as perde (ficam "Sistema", data da restauração e versão 1). Na 005, o mesmo vale para `default_cost_updated_at`, e `cost_per_gram` e `search_text` dos rolos não podem ser inseridas. Na 009, as policies dos materiais de simulação passam a depender de `updated_at`, que o trigger define, e não mais de `created_at`. Na 010, entram `product_cost_history` e a condição de `updated_at` dos materiais de produto; as fotos ficam fora do JSON (D11). Na 011, entram `sales.number` (só aceita valor com `overriding system value` e exige reposicionar a sequência), a condição de `updated_at` dos itens de venda e o trigger da situação. **Resolvida na T002 da 014** (D83 a D88): o pgTAP faz a ida e volta com datas, autoria, números e histórico idênticos. | Resolvida |
| P13 | Confirmar que `CF001` e `CF002` chegam em `error.code` pela `rpc` e que parâmetro `numeric` aceita texto sem perder precisão. Verificado no local com `supabase-js`: os dois chegam em `error.code` (HTTP 400), e texto no limite de cada coluna é gravado exato. O tipo gerado pede `number`, e o `data/` converte o tipo. **Resolvida.** | — |
| P14 | Confirmar que o `decimal.js` funciona na imagem sem violar a CSP. Verificado na imagem com Supabase local: a depreciação é calculada e não há violação nem erro de página. **Resolvida.** | — |
| P15 | Confirmar que o PostgreSQL do projeto aceita `now()` no `check` da data de compra e que o `db lint` não reclama. Verificado no local: a migration aplica, o `check` recusa a data de amanhã e o `db lint` não aponta nada. **Resolvida.** | — |
| P16 | Confirmar que `<input type="date">` funciona pelo teclado e detecta data incompleta no Chromium do Playwright. Verificado: funciona e `badInput` é marcado. O `DateInput` precisa manter o `defaultValue` fixo, senão o React o regrava e o Chromium apaga a data pela metade. A ordem dos campos segue o idioma do navegador, não o da página. **Resolvida.** | — |
| P17 | Confirmar que, com `grant update (status)`, o trigger `track_record` ainda altera versão e autoria e que o `update` com `.select('id')` funciona pelo PostgREST. Verificado no local (pgTAP e `supabase-js`): os dois funcionam; a função `approve_simulation` não é necessária. **Resolvida.** | — |
| P18 | Confirmar que o filtro por tipo com `!inner` devolve e conta cada simulação uma vez, também em `HEAD` e além do fim. Verificado no local com `supabase-js`: dois materiais do mesmo tipo dão uma linha e contam uma vez; `HEAD` devolve o mesmo total; além do fim é `416 PGRST103`; `unit_cost` ordena como número, mesmo lido como texto. **Resolvida.** | — |
| P19 | Confirmar que a policy com `updated_at = now()` aceita as duas funções pelo PostgREST e recusa `insert` e `delete` diretos depois. Verificado no local com `supabase-js`: `create_simulation` e `update_simulation` gravam; o `insert` direto responde `42501` e o `delete` direto não atinge linha. **Resolvida.** | — |
| P20 | No `DecimalInput`, o foco troca o valor formatado pelo texto e desfaz a seleção feita pelo Tab: quem digita por cima de um campo preenchido acrescenta ao número em vez de substituir. Visto na 009 pela imagem; vale para os campos decimais de todo o sistema. A validação recusa o número com casas demais, mas não um inteiro emendado. | Correção própria, a planejar |
| P21 | Confirmar que o `or` com termo entre aspas trata vírgula, parêntese, aspas, `%`, `_` e `*` na busca de produtos. Verificado no local com `supabase-js`: com `"` e `\` escapados dentro das aspas, todos são buscados como texto; o `*` casa com um caractere qualquer (P11). Não foi preciso `search_text`. **Resolvida.** | — |
| P22 | Confirmar os códigos de erro do Storage para tamanho, formato, permissão e ausência. Verificado no local com `supabase-js`: vêm em `error.code` como `EntityTooLarge`, `InvalidMimeType`, `AccessDenied`, `NoSuchKey` e `KeyAlreadyExists`. Baixar sem permissão responde `NoSuchKey`, e `remove` sem permissão não dá erro: devolve lista vazia. **Resolvida.** | — |
| P23 | Confirmar que a migration cria bucket e policies em `storage` pela CLI. Verificado no local, com o usuário `postgres`, por `db reset`; o banco descartável do teste de `db migrate` ganhou um `storage` mínimo. Não conferido em projeto hospedado. **Resolvida.** | — |
| P24 | Confirmar que conta desativada deixa de baixar foto já baixada. Verificado no local: com `cacheControl: '0'` a resposta sai com `max-age=0`, e a conta desativada recebe `NoSuchKey` logo depois de ter baixado o arquivo. **Resolvida.** | — |
| P25 | Confirmar que a lista com `sale_items` embutida duas vezes, uma com `!inner`, devolve e conta cada venda uma vez, com todos os itens, inclusive com o produto repetido. Verificado no local com `supabase-js`: uma linha e uma contagem por venda, com os três itens e o produto em duas linhas; além do fim, o total correto. A alternativa do plano não foi necessária. **Resolvida.** | — |
| P26 | Confirmar que o `insert` por usuário comum funciona com `number` em `identity`, sem `grant` na sequência. Verificado no local por pgTAP: funciona. **Resolvida.** | — |
| P27 | Em `useListParams`, um filtro escolhido antes de a tela redesenhar após o anterior apaga o anterior. Visto na 011 pelo Playwright (4 falhas em 8 repetições sem espera); vale para todas as listagens. Não foi reproduzido à mão. Corrigido na 013 (T001): `useListParams` parte do último pedido até o endereço mudar; sem a correção, o teste falha em 5 de 8 repetições, e com ela passa em 8. **Resolvida.** | — |
| P28 | Confirmar que uma função que devolve tabela aceita `coluna::text`, ordena pela coluna numérica e aceita `range` e `count: 'exact'`. Verificado no local com `supabase-js`: funciona, a ordem é numérica mesmo com a coluna lida como texto e além do fim é `416 PGRST103`. A coluna de ordenação precisa estar no `select`; fora dele, `42703`. **Resolvida.** | — |
| P29 | Confirmar que o download por `Blob` funciona na imagem, sem violar a CSP. Verificado na imagem com Supabase local: os arquivos são baixados, sem violação nem erro de página. **Resolvida.** | — |
| P30 | Confirmar que o Excel em português abre os arquivos CSV com um duplo clique e mostra `=1+1` e `00123` como texto. Conferido pelo usuário em 25/12/2026, pelo roteiro da T009 da 013, sem problemas. **Resolvida.** | — |
| P31 | Confirmar que `disable trigger` e `lock table` funcionam em função `definer` chamada pelo PostgREST e que o ensaio os desfaz. | **Confirmado na T002:** protótipo pelo `supabase-js` e pgTAP com ensaio sem efeito e gatilhos ligados depois de sucesso, falha e ensaio. | Resolvida |
| P32 | **Confirmado na T001 (local, 25/12/2026):** com 50,9 MB (31 mil vendas e 62 mil itens), pelo `supabase-js`: `begin_backup_export` 1,6 s; 192 partes lidas em 1,7 s (máx. 25 ms) e enviadas em 3,7 s (máx. 48 ms); ensaio 2,4 s; aplicação 2,5 s. O `statement_timeout` da função vale pela API: 10 s passam, e sem ele a chamada cai em 8 s (`57014`). Na T009, pela imagem, com 49,4 MB: a chamada mais lenta levou 2,5 s (`apply_backup_import`). | Resolvida |
| P33 | Confirmar P31 e P32 em projeto hospedado, no plano gratuito, sem dados reais. | Spec 014, pelo usuário |
| P34 | **Confirmado na T009:** depois de importar, `user list`, `user enable` e `user delete` funcionam com o perfil criado `disabled` para um login sem perfil; perfis `deleted` sem login não aparecem na lista. | Resolvida |
