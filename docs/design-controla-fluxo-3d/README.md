# Design do aplicativo

Design completo do aplicativo, aprovado em 27/12/2026. É a entrada da spec [M003](../prompts/003-app-shell-ui.md). O pedido que o gerou está no repositório web, em `docs/prompts/design/`.

O original editável está no Claude Design: <https://claude.ai/artifact/UZBY3eqo4daEPz6j1zzQJa>

| Arquivo | O que é |
| --- | --- |
| [`prototipo.html`](prototipo.html) | Protótipo navegável com todas as telas. Abre no navegador, sem instalar nada. |
| [`telas/`](telas/) | Imagem de cada tela, em 390 × 844. |
| [`tokens.md`](tokens.md) e [`tokens.json`](tokens.json) | Cores, tipografia, espaçamento, raios e movimento. |
| [`componentes.md`](componentes.md) | Componentes, variações, estados e onde aparecem. |
| [`mapa-de-telas.md`](mapa-de-telas.md) | Rota, transição, spec e destino de cada tela. |
| [`decisoes.md`](decisoes.md) | O que foi decidido sem estar no pedido. Aprovado. |
| [`flutter/lib/`](flutter/lib/) | Tema e componentes em Dart. |

## Levar para o aplicativo

Estes passos são tarefas da spec `003-app-shell-ui`.

1. Mantenha esta pasta em `docs/design-controla-fluxo-3d/`.
2. Copie `flutter/lib/app/theme/`, `flutter/lib/app/gallery/` e `flutter/lib/shared/components/` para os mesmos caminhos em `lib/`.
3. Instale os ícones: `flutter pub add lucide_icons_flutter`.
4. Aplique o tema: `MaterialApp.router(theme: buildAppTheme(), ...)`.
5. Rode `flutter analyze` e abra a `ComponentGalleryPage`, só no ambiente de desenvolvimento.

O código exige Flutter 3.27 ou mais novo, por causa de `spacing` em `Row` e `Column`. Em 27/12/2026, o `flutter analyze` no Flutter 3.47.8, com `lucide_icons_flutter` 4.0.5, não encontrou erros: só uma importação sem uso em `cf_profit_ledger.dart` e quatro sugestões de estilo. **O código ainda não foi executado em aparelho.** Se um nome de ícone não existir na versão instalada, corrija em `app_icons.dart`, o único arquivo que usa o pacote.

## Regras dos componentes

- Recebem texto já formatado. Nenhum formata, converte ou calcula valor.
- Os `double` de `CfPriceRuler`, `CfProfitLedger` e `CfCostBars` são posição na tela, de 0 a 1. Se a verificação da RN-M001-02 os acusar, essa é a exceção.
- Dado ausente é `null` e aparece como travessão, lido como "não informado".
- Nenhuma tela define cor ou tamanho: usa `context.colors`, `AppText` e `AppSpacing`.

## Limites do protótipo

- As contas de Nova simulação, Registrar venda, Testar um preço, Novo rolo e canal funcionam, mas em JavaScript comum. A referência é o motor do web (M007).
- As demais telas mostram dados fixos. Digitar em uma não muda a outra.
- As fotos de produto são formas de exemplo.
