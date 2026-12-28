# Tokens

Os mesmos valores estão em [`tokens.json`](tokens.json) e em [`flutter/lib/app/theme/`](flutter/lib/app/theme/). Se mudar um, mude os três.

## Cores

| Token | Valor | Uso |
| --- | --- | --- |
| `background` | `#FFFFFF` | Fundo e cartão |
| `surface` | `#F5F5F5` | Superfície secundária |
| `surfaceNav` | `#F5F7F9` | Navegação e resumo fixo |
| `text` | `#0A0A0A` | Texto e valores |
| `textSecondary` | `#636363` | Rótulos e apoio |
| `border` | `#E5E5E5` | Divisórias, desabilitado e faixa sem conexão |
| `borderField` | `#868686` | Borda de campo |
| `action` | `#171717` | Ação principal |
| `onAction` | `#FAFAFA` | Texto sobre a ação |
| `highlight` | `#1554B8` | Seleção, links e foco |
| `highlightSoft` | `#DCE9FD` | Fundo da seleção e de aviso informativo |
| `profit` | `#197037` | Lucro e sucesso |
| `profitSoft` | `#E8F3EB` | Fundo de sucesso |
| `loss` | `#C9000C` | Prejuízo e erro |
| `lossSoft` | `#FDECEC` | Fundo de erro |
| `warning` | `#8A4B00` | Pendência e cadastro incompleto |
| `warningSoft` | `#FFF4E5` | Fundo de pendência |
| `chart1` | `#1554B8` | Faturamento |
| `chart2` | `#33854A` | Lucro no gráfico |
| `chart3` | `#BB6802` | Terceira série |

## Tipografia

Fonte do sistema: SF Pro no iOS e Roboto no Android. Algarismos tabulares em tudo.

| Token | Tamanho | Linha | Peso | Ampliação máxima | Uso |
| --- | ---: | ---: | ---: | ---: | --- |
| `display` | 36 | 42 | 600 | 1,5× | Valor principal da tela |
| `headline` | 24 | 30 | 600 | 2× | Valor de apoio e título de aba |
| `title` | 20 | 26 | 600 | 2× | Diálogos e valores médios |
| `section` | 18 | 24 | 600 | 2× | Título de seção, folha e tela interna |
| `bodyStrong` | 16 | 22 | 600 | 2× | Nome do item, valor em lista e botão |
| `body` | 16 | 22 | 400 | 2× | Texto e campos |
| `label` | 14 | 20 | 500 | 2× | Rótulo de campo e situação |
| `support` | 14 | 20 | 400 | 2× | Origem, ajuda e apoio |
| `nav` | 12 | 16 | 500 | 1,15× | Só na barra inferior |

O cabeçalho de tela interna usa `section`, com ampliação de até 1,4×.

## Espaçamento, raios e tamanhos

| Grupo | Valores |
| --- | --- |
| Espaçamento | `xs` 4, `sm` 8, `md` 12, `lg` 16, `xl` 24, `xxl` 32. Margem lateral: 16 |
| Raios | `small` 6, `medium` 10, `sheet` e `dialog` 16 |
| Tamanhos | toque 48, campo e botão 52, cabeçalho 56, ícone 24, 20 e 16 |

## Elevação e movimento

- Sem sombra. Folhas e diálogos se separam pelo fundo escurecido em 50%.
- Folha: 240 ms. Seção que abre: 180 ms. Troca de tela: a do sistema.
- Com "reduzir movimento" ligado no aparelho, tudo é imediato.
