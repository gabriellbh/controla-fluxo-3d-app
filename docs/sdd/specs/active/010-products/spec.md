# 010 — Catálogo de produtos

**Status:** `planned` · **Aprovada em:** 28/12/2026 · **Depende de:** 008 e 009 · **Entrada:** [M010](../../../../prompts/010-products.md) · **Web:** [010](../../../../web/sdd/specs/archive/2026/010-products/spec.md)

## 1. Objetivo

Consultar o catálogo diante do cliente, sabendo até quanto dá para descontar, e cadastrar produtos com foto tirada na hora.

## 2. Escopo

**Inclui:** lista, detalhe, criação a partir de simulação ou à mão, edição, cópia, ativação, exclusão, foto, categorias, recálculo, custo informado e histórico de custos; "Criar produto" e produtos originados no detalhe da simulação. Produtos passa a ser a segunda aba.

**Não inclui**

| Item | Onde fica |
| --- | --- |
| "Vender" e resumo das vendas no detalhe (partes da RF-M010-02 e da RF-M010-03) | M011, decidido em 28/12/2026 |
| Compartilhar foto e preço | Fora da primeira versão, decidido em 28/12/2026 |
| Mais de uma foto, estoque, variações | Fora, como no web |

A recusa de excluir produto com venda **entra aqui**: o web já registra vendas no mesmo banco.

## 3. Dados

Campos e limites da [§5 da 010 do web](../../../../web/sdd/specs/archive/2026/010-products/spec.md#5-dados), sem mudança, exceto o limite da foto (RN-M010-02).

## 4. Requisitos funcionais

### Consultar

- **RF-M010-01** — Listar miniatura, nome, SKU, custo, preço, margem estimada e, se inativo, a situação. Buscar por nome ou SKU; filtrar por situação e categoria, com "Sem categoria"; ordenar por Mais recentes, Nome, Menor custo e Maior preço.
- **RF-M010-02** — No topo do detalhe: foto, preço, régua com custo, mínimo e preço, "Dá para descontar até", lucro e margem estimados.
- **RF-M010-03** — Abaixo: composição do custo, dados técnicos, histórico de custos, simulação de origem, observações e autoria.

### Criar e alterar

- **RF-M010-04** — Criar por "Criar produto", em simulação aprovada; "Aprovar e criar produto", em análise; ou "Novo produto", digitando o custo, com dados técnicos opcionais.
- **RF-M010-05** — "Editar" visível no detalhe. No menu: "Recalcular custo", se há dados técnicos; "Informar custo"; "Duplicar"; "Inativar" ou "Ativar"; "Excluir". Produto com venda não é excluído, e a tela oferece inativar.
- **RF-M010-06** — Recalcular mostra o que mudou nos cadastros e, antes e depois, custo, mínimo, sugerido, lucro e margem no preço atual. Mudar o preço para o novo sugerido é escolha separada, desmarcada. Informar custo mostra o anterior e o novo e avisa se a composição será descartada.
- **RF-M010-07** — Criar categoria dentro do cadastro; criar, renomear e excluir em tela própria, aberta pelos filtros e pela escolha de categoria.
- **RF-M010-10** — Em produto sem dados técnicos, avisar quando as taxas do canal mudaram e oferecer "Atualizar taxas do canal".

### Foto

- **RF-M010-08** — Tirar com a câmera ou escolher da galeria, recortar em quadrado se quiser, ver antes de salvar, trocar e remover.
- **RF-M010-09** — Pedir a permissão da câmera só ao usá-la. Negada, explicar e manter a galeria. A galeria usa o seletor do sistema, sem acesso a todas as fotos.

### Nas simulações

- **RF-M010-11** — O detalhe da simulação lista os produtos originados, com link, e a exclusão informa quantos são e que continuam.

## 5. Regras

Do web: RN-010-01 a RN-010-25, com as mudanças abaixo.

- **RN-M010-01** — O preço mínimo é calculado pelo motor com o custo e as taxas **atuais do produto**, não lido da composição. Taxa por pedido sem unidades informadas considera 1.
- **RN-M010-02** — O limite de 2 MB vale para o arquivo já reduzido. *Substitui parte da RN-010-22.*
- **RN-M010-03** — Qualquer formato que o aparelho consiga ler, inclusive HEIC, vira JPG. O que não puder ser lido é recusado com explicação.
- **RN-M010-04** — A lista baixa só miniaturas. As fotos ficam só em memória, e sair da conta ou perder o acesso as apaga.
- **RN-M010-05** — Falha no envio ou na gravação mantém a foto anterior e o formulário aberto, com a foto nova ainda escolhida.
- **RN-M010-06** — O arquivo enviado não tem metadados. A orientação é aplicada à imagem.
- **RN-M010-07** — Produto cuja composição foi salva com regras de cálculo mais novas pode ser consultado, ativado, inativado e excluído. Editar, duplicar, recalcular e informar custo pedem a atualização do aplicativo (RN-M007-06), assim como criar produto de uma simulação com regras mais novas.
- **RN-M010-08** — Cadastro de produto não tem rascunho (DM17): sair com alteração pergunta se é para descartar.
- **RN-M010-09** — O que o detalhe da simulação mostra sobre produtos é informação de apoio (DA14). Sem conseguir contar, a exclusão diz só que os originados continuam.

## 6. Telas

| Tela | Rota | Design |
| --- | --- | --- |
| Lista | `/products` | [Produtos](../../../../design-controla-fluxo-3d/telas/3-produtos/Produtos.png), [Filtros](../../../../design-controla-fluxo-3d/telas/3-produtos/ProdutoFiltros.png) |
| Detalhe | `/products/:id` | [Detalhe](../../../../design-controla-fluxo-3d/telas/3-produtos/ProdutoDetalhe.png), [Menu](../../../../design-controla-fluxo-3d/telas/3-produtos/ProdutoMenu.png), [Exclusão recusada](../../../../design-controla-fluxo-3d/telas/7-acesso-e-estados/ExcluirRecusado.png) |
| Novo | `/products/new`, com `?simulation=:id` ou `?from=:id` | [Novo](../../../../design-controla-fluxo-3d/telas/3-produtos/ProdutoNovo.png), [Foto](../../../../design-controla-fluxo-3d/telas/3-produtos/ProdutoFoto.png), [Com foto](../../../../design-controla-fluxo-3d/telas/3-produtos/ProdutoComFoto.png) |
| Edição | `/products/:id/edit` | o mesmo formulário |
| Recalcular | sobre o detalhe | [Recalcular](../../../../design-controla-fluxo-3d/telas/3-produtos/ProdutoRecalcular.png) |
| Informar custo, recorte, câmera negada | sobre a atual | sem desenho; montadas com os componentes `Cf…` |
| Categorias | `/products/categories` | [Categorias](../../../../design-controla-fluxo-3d/telas/3-produtos/Categorias.png) |

**Diferenças em relação ao design**

- Até a M011, "Editar" ocupa o lugar de "Vender", e "Vendas concluídas" não aparece.
- A lista mostra um produto com preço "—". Isso não ocorre: o preço é obrigatório no banco.
- O botão dos filtros diz "Ver produtos", sem a contagem, como nas outras listas.
- "Recalcular" ganha a lista do que mudou, os substitutos, o sugerido e a margem, que o web exige.
- "Informar custo" e "Atualizar taxas do canal" não estão no menu desenhado.

### Mensagens

Valem as da [§8 da 010 do web](../../../../web/sdd/specs/archive/2026/010-products/spec.md#8-telas), menos a do arquivo acima de 2 MB. Próprias:

| Situação | Conteúdo |
| --- | --- |
| Câmera negada | "O aplicativo não tem acesso à câmera.", "Libere nos Ajustes do aparelho ou escolha da galeria." e "Escolher da galeria" |
| Foto ilegível | "Não foi possível ler esta imagem. Escolha outra ou tire uma foto." |
| Preparando a foto | Indicador no lugar da foto; salvar espera terminar |
| Exclusão recusada | "Suporte de fone não pode ser excluído", o texto do design, "Inativar produto" e "Voltar" |
| Excluir simulação com produtos | "Ela originou 2 produtos, que continuam no catálogo." |
| Regras mais novas | A tela da 009, com "Este produto foi salvo com regras de cálculo mais novas. Você ainda pode consultá-lo." |

## 7. Critérios de aceite

- **CA-M010-01** — Produto criado de simulação no aplicativo tem custo idêntico, em todos os dígitos, ao criado no web.
- **CA-M010-02** — Uma foto de 12 MP em HEIC é salva e aparece no web, na orientação certa e sem localização nos metadados.
- **CA-M010-03** — Cair a rede durante o envio não deixa o produto sem foto.
- **CA-M010-04** — SKU `abc-1` é recusado se existir `ABC-1`, junto ao campo.
- **CA-M010-05** — Recalcular mostra antes e depois, e o preço só muda se a opção for marcada.
- **CA-M010-06** — Sem permissão de câmera, ainda é possível cadastrar com foto da galeria.
- **CA-M010-07** — Rolar 200 produtos com foto é fluido em aparelho intermediário.
- **CA-M010-08** — Os casos de teste do web para o recálculo passam com os mesmos valores.
- **CA-M010-09** — "Aprovar e criar produto" e desistir mantém a simulação em análise; salvar a aprova.
- **CA-M010-10** — Trocar o canal muda o mínimo e a margem na hora, sem mudar custo nem sugerido.
- **CA-M010-11** — Informar o custo registra o anterior, descarta a composição e libera os dados técnicos.
- **CA-M010-12** — Excluir a cópia não apaga a foto do original.
- **CA-M010-13** — Produto vendido no web não é excluído pelo aplicativo, e pode ser inativado ali mesmo.
- **CA-M010-14** — O mesmo produto editado nos dois sistemas gera conflito para o segundo.
- **CA-M010-15** — Depois de sair da conta, nenhuma foto fica no armazenamento do aparelho.
- **CA-M010-16** — Cadastrar um produto com foto funciona só com o leitor de tela, em 360 px e com fonte em 200%.

## 8. Pontos confirmados em 28/12/2026

1. **Pacotes.** Dois novos, `image_picker` (câmera e galeria) e `image` (gravar o JPG). Leitura de HEIC, redução e recorte usam o próprio Flutter. Só são fixados depois do protótipo da T001.
2. **Recorte.** Só em quadrado, a forma em que a foto aparece no aplicativo, e sempre opcional.
3. **Regras mais novas.** Vale a RN-M010-07. Sem ela, o aplicativo poderia gravar em um produto que não sabe recalcular.
4. **Formulário perdido durante a foto.** O Android pode encerrar o aplicativo enquanto a câmera está aberta, e o cadastro não tem rascunho (DM17). Risco aceito: a foto é o primeiro campo, quando há pouco digitado.

Não há pendência de requisito.
