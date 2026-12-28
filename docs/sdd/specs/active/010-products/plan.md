# 010 — Plano técnico

[Spec](spec.md) · [Tarefas](tasks.md) · Referência: `src/features/products/` do repositório web. Nenhum pedido ao banco.

## 1. Estrutura

```text
lib/features/products/
  domain/        product.dart, product_filters.dart, estimate.dart, channel_fees.dart,
                 recalculate.dart, product_from.dart, category.dart, photo.dart,
                 product_repository.dart, category_repository.dart, photo_repository.dart,
                 save_product.dart       caso de uso: foto e produto (DA1)
  data/          product_dto, category_dto, datasources e repositórios
  presentation/  list/, detail/, form/, cost/, photo/, categories/, origin/, products_area.dart
lib/infrastructure/images/    leitura, recorte, redução e JPG
lib/app/                      encaixes no detalhe da simulação
```

`products` usa `simulations` e as features que ela usa; nenhuma a conhece (D68). O detalhe da simulação ganha dois encaixes, preenchidos em `app/` (DA13): seção de produtos com a ação de criar, e texto do aviso de exclusão.

## 2. Domínio

- **`Product`** em três grupos: comercial, técnico (`TechnicalData?`) e composição (`CostingSnapshot?`, da 008). Composição sempre traz os técnicos.
- **`estimate`**: `evaluatePrice` com unidades vazias valendo 1. **`minimumPrice`**: o `minimum` de `quotePrice`, com as taxas do produto e margem zero, que não entra nele. Nenhuma fórmula nova.
- **`planRecalculation`**, porte de `recalculate.ts` sobre `planUpdate` da 009. O que não pode se perder: reserva e margem entram sempre como ajuste; canal trocado descarta só as marcas de taxas; `antes` vem do que está salvo; a consideração de 1 unidade não é gravada.
- **`feesChanged`**, **`productFromSimulation`** e **`productFromCopy`**: portes diretos.

**Mudança na 008/009:** `savedValuesOf` recebe `CostingSnapshot`, e não `Simulation`, e `toCosting` fica separada de `toSnapshot`, como no web. Se a 009 já as escrever assim, a T002 só confere.

## 3. Dados

| Ação | Como |
| --- | --- |
| Lista | comerciais, taxas, `photo_id` e categoria; decimais com `::text`; coluna da ordem e `id` |
| Busca | `or` com `ilike` em `name` e `sku`, termo entre aspas, com `"` e `\` escapados |
| Detalhe | todas as colunas, materiais, categoria, simulação e autoria |
| Histórico | `product_cost_history`, 20 por vez, mais recentes primeiro |
| Originados | `id, name, is_active` por `simulation_id` |
| Manual e cópia | `create_product` |
| De simulação | `create_product_from_simulation(p_simulation_id, p_version, p_product)`: o custo é copiado no banco |
| Editar, recalcular, informar | `update_product`, `recalculate_product`, `set_product_cost` |
| Situação e exclusão | direto; `23503` ao excluir é `inUse` |
| Categorias | direto, com a contagem de produtos |

- Os parâmetros seguem `productMapper.ts`; as colunas do retrato vêm de `costing_dto.dart` (008).
- `CF001` em `create_product_from_simulation` é "A simulação foi alterada", e não conflito do produto.
- Criar e recalcular publicam em `RecordChanges` de produtos; aprovar junto publica também em simulações. Excluir simulação ou categoria publica em produtos, porque muda a versão deles.

## 4. Foto

```text
câmera ou galeria ─► bytes ─► ler e orientar ─► recortar? ─► 1.200 e 160 px ─► JPG 85% ─► prévia
```

- **Ler:** `ui.ImageDescriptor` e `instantiateCodec` com tamanho reduzido, para 12 MP não ocupar a memória inteira. O decodificador do sistema lê HEIC no iOS e, no Android, a partir do 9; no 8, a imagem é recusada com a mensagem da spec.
- **Desenhar:** em `Canvas` com fundo branco, o que aplica recorte, redução e transparência. Nunca amplia.
- **Gravar:** `image`, só para `encodeJpg`, em `Isolate`. O arquivo nasce dos pixels, sem metadados (RN-M010-06).
- **Recortar:** tela própria com `InteractiveViewer` e quadrado fixo. Tem botões de aproximar, afastar e mover, para uso sem gesto (RNF-M003-03).
- **Escolher:** `image_picker` com `requestFullMetadata: false`. No Android, a câmera é a do sistema, e o aplicativo **não** declara `CAMERA`, o que evitaria a tela de permissão. No iOS, `NSCameraUsageDescription`, em português; `NSPhotoLibraryUsageDescription` é exigida pela loja, mesmo sem uso.
- O `image_picker` deixa uma cópia da foto na pasta temporária do aplicativo: ela é apagada assim que os bytes são lidos, também em caso de falha (CA-M010-15).
- `retrieveLostData`, na abertura, só apaga o arquivo: sem rascunho, não há formulário para receber a foto.

**Enviar e gravar**, em `SaveProduct`:

1. Envia as duas com `photo_id` novo, UUID minúsculo e `cacheControl: '0'`.
2. Grava o produto.
3. Apaga a antiga.

| Falha | Efeito |
| --- | --- |
| no 1, inclusive com resultado desconhecido | tenta apagar as novas; "Nada foi salvo" |
| no 2, recusada | tenta apagar as novas; o formulário mantém a foto escolhida |
| no 2, resultado desconhecido | nada é apagado: o banco pode ter gravado |
| no 3 | sem aviso; sobra um arquivo sem uso, como no web |

Na cópia, a foto do original é baixada e enviada como nova.

**Exibir:** `PhotoCache`, por conta (`PerAccount`), em memória, com limite de 30 MB e descarte do mais antigo. Guarda os bytes por `photo_id` e tamanho, com um pedido por foto. A `ImageCache` do Flutter é limpa junto, ao sair. Miniatura que falha mostra o ícone neutro, sem afetar a linha.

## 5. Telas

- **Formulário:** `RecordFormCubit<ProductValues>` e `RecordFormScaffold`, com o resumo de margem e lucro. `LoadSources` (008) traz canais, impressoras e materiais, e a folha de material da 008 é reaproveitada nos dados técnicos.
- De simulação: custo, técnicos e taxas só para leitura; o botão vira "Aprovar e salvar" em análise. Se ela já originou produtos, aviso com links.
- **Recalcular:** as linhas de antes e depois e os substitutos de `simulations/presentation/update/` (009). Pendência usa os textos e atalhos da 008. O plano mostrado é o gravado.
- **Detalhe:** composição com os blocos de `result/` (008).
- **Área:** segunda de `appAreas`. `new` e `categories` antes de `:id`.
- **Regras mais novas:** conferidas no destino (DA18).

## 6. Testes

| Prova | Tipo |
| --- | --- |
| Casos do web para `estimate`, `channelFees`, `recalculate` e `productFrom`; mínimo com e sem taxa por pedido; mapper dos três grupos | unitário |
| `SaveProduct` com falha em cada passo; `PhotoCache`: limite, um pedido por foto, limpeza ao sair | unitário |
| Imagem: PNG transparente, menor que 160 px, muito larga, com orientação e localização; o JPG não tem EXIF | unitário |
| Lista, filtros, três formas de criar, edição, conflito, SKU repetido, recálculo, custo, categorias, exclusão recusada, encaixes, 360 px com fonte em 200% | widget |
| As cinco funções; busca com vírgula, aspas, `%` e `_`; custo igual ao da simulação em todos os dígitos; produto com venda; códigos do Storage (PM5) | contrato |
| HEIC de 12 MP, permissão negada, rede caindo no envio, 200 fotos em modo profile, web no mesmo banco, leitor de tela | manual, em aparelho |

## 7. Decisão e verificações

Registradas em [`architecture.md`](../../../project/architecture.md) em 28/12/2026.

| ID | Decisão | Motivo |
| --- | --- | --- |
| DA19 | Foto é lida e desenhada pelo Flutter e gravada em JPG pelo pacote `image`. Sem plugin nativo de compressão ou recorte. | O arquivo sai sem metadados por construção, e o recorte segue o design e a acessibilidade do aplicativo. |

| ID | Verificar | Se falhar |
| --- | --- | --- |
| PM5 | Códigos de erro do Storage no cliente Dart | Mapear pelo `status` |
| PM9 | HEIC de 12 MP em aparelho: leitura, orientação, memória, menos de 2 s, sem localização; câmera sem declarar `CAMERA` no Android | `flutter_image_compress` para ler e reduzir; `image_cropper` se o recorte próprio não servir |

## 8. Riscos

| Risco | Resposta |
| --- | --- |
| Foto de câmera ocupar memória demais | Leitura já reduzida; PM9 mede antes de a tela existir |
| Android encerrar o aplicativo com a câmera aberta | Aceito na spec §8; a foto é o primeiro campo |
| Arquivo sem uso no Storage | Aceito no web: custa espaço, não dados |
| Spec grande | Foto, custo e categorias são tarefas separadas; a lista e o detalhe funcionam antes delas |
