# Arquitetura

Visão técnica duradoura. Até a 001 ser implementada, tudo aqui é **planejado**.

## Visão geral

```text
Tela ── BLoC/Cubit ── interface do repositório (domain)
                            │
                     repositório (data) ── datasource ── cliente Supabase (infrastructure)
```

- `app/`: início, ambiente, injeção, rotas, tema, casca com as abas e galeria.
- `core/`: `decimal.dart` (tipo e leitura), `decimal_math.dart` (contas), `errors/`, `records.dart` (identidade, versão e avisos de mudança).
- `infrastructure/`: cliente HTTP, cliente Supabase, sessão segura, paginação, conexão, rascunhos.
- `shared/`: `components/`, `format/`, `fields/`, `lists/`, `forms/`.
- `features/<nome>/`: `domain/`, `data/`, `presentation/`.

## Ambientes

| | Desenvolvimento | Produção |
| --- | --- | --- |
| Flavor | `dev` | `prod` |
| Identificador | `br.com.controle3d.dev` | `br.com.controle3d` |
| Nome | Controla Fluxo Dev | Controla Fluxo 3D |
| Configuração | `config/dev.json` | `config/prod.json` |
| Supabase | local, do repositório web | projeto hospedado |
| HTTP sem TLS | permitido | proibido |

Os arquivos `config/*.json` ficam fora do Git. O repositório tem só `config/example.json`.

## Decisões técnicas

| ID | Decisão | Motivo |
| --- | --- | --- |
| DA1 | BLoC usa a interface do repositório; caso de uso só quando coordena mais de uma dependência. | Caso de uso que só repassa a chamada é código sem função. |
| DA2 | Configuração por `--dart-define-from-file`, conferida antes do build e na abertura. | Nativo do Flutter, sem pacote. |
| DA3 | Código gerado (`*.g.dart`, `*.freezed.dart`, `injection.config.dart`) é versionado, e a integração contínua confere se está atual. | Clonar e executar com um comando só. |
| DA4 | Versão do Flutter fixada no `pubspec.yaml` e lida pelo GitHub Actions. | Mesmo resultado na máquina e no servidor. |
| DA5 | Repetição automática fica no repositório, por `retryRead`, e é desligada no cliente. | Função de leitura e de gravação usam o mesmo `POST`; só o repositório sabe qual é. |
| DA6 | Gravação interrompida depois do envio é `unknownResult`, e não `unavailable`. | Repetir pode duplicar a venda (RN-M001-04). |
| DA7 | Quem grava publica em `RecordChanges`; listas e detalhes abertos escutam e releem. | Cada tela se atualiza sem conhecer as outras. |
| DA8 | As áreas do aplicativo vêm de uma lista única, `appAreas`, com aba, rotas e linha em "Mais". | Área nova aparece ao entrar na lista (RF-M003-06). |
| DA9 | Teste de contrato roda só na máquina, contra o Supabase local do repositório web. | O GitHub Actions deste repositório não tem as migrations. |
| DA10 | Android a partir do 8.0 (API 26); iOS a partir do 15. | Mesma base do `dot-beauty-app` no Android. Se um pacote exigir mais, vale a exigência dele, com registro aqui. |
| DA11 | Rascunho em arquivo JSON na área privada, por conta e tipo, atrás da interface `DraftStore`. | Um registro por vez não justifica banco local. |
| DA12 | `allowBackup="false"` no Android; no iOS, sessão com acesso só neste aparelho. | A sessão não vai para o backup (RN-M002-01). |
| DA13 | Pendência que depende de outra feature chega pronta, montada em `app/`. | `printers` depende de `settings` (006); o contrário fecharia um ciclo. |
| DA14 | Informação de apoio vinda de outra feature nunca impede a tela de abrir. | O detalhe da impressora funciona sem o valor geral de manutenção. |
| DA15 | A aritmética de `core/` guarda 60 dígitos significativos, como o `decimal.js` do web. | Os dois sistemas gravam o mesmo número; ser mais exato também seria divergir. |
| DA16 | Lista para escolha lê em blocos até acabar. | O limite de linhas do PostgREST cortaria em silêncio. |
| DA17 | Rascunho guarda o texto digitado e tem versão própria. | Um campo pela metade também volta, e o formato muda sem quebrar a abertura. |
| DA18 | Tela que recalcula um registro salvo confere a versão das regras no próprio destino. | Um atalho ou endereço direto não pode contornar o bloqueio do botão. |
| DA19 | Foto é lida e desenhada pelo Flutter e gravada em JPG pelo pacote `image`, sem plugin nativo de compressão ou recorte. Depende da PM9. | O arquivo sai sem metadados por construção, e o recorte segue o design e a acessibilidade do aplicativo. |
| DA20 | `core/decimal_math.dart` calcula com `BigInt` e escala, sem o pacote `decimal`. | Com o pacote, a simulação mais 20 canais levava 78 ms no aparelho (limite: 16). Os vetores do web provam o resultado. |

## Dependência entre specs

`001 → 002 → 003 → 005 → 004 → 006 → 007 → 008 → 009 → 010`. O número segue o do web; a ordem de implementação põe materiais antes de impressoras, porque a potência por material usa os tipos.

## Pendências técnicas

| ID | Verificar | Spec |
| --- | --- | --- |
| PM1 | **Resolvida (27/12/2026):** com `::text`, o decimal volta idêntico em `select` e em `rpc`, com ordem, intervalo e contagem; a gravação envia texto. `test/contract/decimal_contract_test.dart` | 001 |
| PM2 | **Resolvida (28/12/2026):** `UserAttributes.currentPassword` do `updateUser` serve; o servidor local recusa a troca sem a senha atual ou com ela errada. `test/contract/auth_contract_test.dart`. Em produção, depende de `require_current_password` ligado no projeto hospedado | 002 |
| PM3 | Sessão segura após fechar e após reinstalar no iOS. **Adiada pelo usuário em 28/12/2026, não verificada**; inclui o CA-M002-07 | M015 (era da 002) |
| PM7 | **Resolvida (28/12/2026):** `active:filament_rolls(count), archived:filament_rolls(count)`, com `is_archived` filtrado em cada apelido, devolve as duas contagens na consulta da lista. `test/contract/material_type_contract_test.dart` | 005 |
| PM8 | **Resolvida (29/12/2026):** `context.push` de um formulário da aba "Mais", com o de Simulações no navegador raiz, volta ao primeiro com o estado intacto, sem rota alternativa. `test/app/shell/stacked_forms_test.dart` | 008 |
| PM4 | **Resolvida (28/12/2026):** os 6.325 vetores do web passam, texto com texto. `test/features/pricing/vectors_test.dart` | 007 |
| PM5 | **Resolvida (29/12/2026):** o envio responde 409 `Duplicate`, 413 `Payload too large` e 415 `invalid_mime_type`; o `download` de arquivo ausente chega como status 400, com o 404 `NoSuchKey` dentro do texto. O mapeamento é pelo status, em `infrastructure/supabase/supabase_errors.dart`. `test/contract/photo_contract_test.dart` | 010 |
| PM9 | Foto HEIC de 12 MP em aparelho: leitura, orientação, memória, tempo e metadados; câmera sem declarar `CAMERA` no Android | 010 |

## Pendências para o repositório web

- **Gerador de vetores de paridade** (W001 da [007](../specs/archive/2026/007-pricing-engine/tasks.md)): `scripts/pricing-vectors.ts` criado em 28/12/2026, **ainda sem commit no web**.
- Antes de mudar coluna, função ou parâmetro, conferir o [contrato](../../prompts/supabase-contract.md#compatibilidade).
- A M015 vai precisar de uma função que informe a versão mínima do aplicativo.
