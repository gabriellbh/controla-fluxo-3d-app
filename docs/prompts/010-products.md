# M010 — Catálogo de produtos

**Depende de:** M008, M009. **Web:** 010.

## Objetivo

Consultar o catálogo diante do cliente e cadastrar produtos, com foto tirada na hora.

## Regras do web que valem

Dados da §5 da 010, RN-010-01 a RN-010-25 e RF-010-01 a RF-010-18. Fotos seguem o [contrato](supabase-contract.md#fotos).

## Requisitos funcionais

### Consultar

- **RF-M010-01** — Listar miniatura, nome, SKU, custo, preço, margem estimada e situação. Buscar por nome ou SKU; filtrar por categoria e situação; ordenar por data, nome, custo e preço.
- **RF-M010-02** — No topo do detalhe, foto, preço, **preço mínimo**, lucro e margem estimados, e a ação **Vender**, que abre a venda com o produto.
- **RF-M010-03** — Abaixo, resumo das vendas concluídas, composição do custo, dados técnicos, histórico de custos, simulação de origem e autoria.

### Criar e alterar

- **RF-M010-04** — Criar a partir de simulação aprovada, "Aprovar e criar produto" ou digitar o custo.
- **RF-M010-05** — Editar, Duplicar, Ativar ou Inativar e Excluir. Produto com venda não é excluído, e o aplicativo oferece inativar.
- **RF-M010-06** — Recalcular custo e Informar custo, com antes e depois. Aplicar o novo preço sugerido é escolha separada, desmarcada.
- **RF-M010-07** — Criar categoria dentro do cadastro; gerenciar categorias em tela própria.

### Foto

- **RF-M010-08** — Tirar com a câmera ou escolher da galeria, recortar se quiser, ver antes de salvar, trocar e remover.
- **RF-M010-09** — Pedir a permissão da câmera só ao usá-la. Negada, explicar e manter a galeria disponível. A galeria usa o seletor do sistema, sem pedir acesso a todas as fotos.

## Regras

- **RN-M010-01** — O preço mínimo exibido é calculado pelo motor com o custo e as taxas **atuais do produto**, e não lido da composição: trocar o canal muda as taxas sem recalculá-la (RN-010-07). Taxa por pedido sem unidades informadas considera 1.
- **RN-M010-02** — A foto original pode passar de 2 MB, comum em câmera de celular: o limite vale para o arquivo **já reduzido**. É a única diferença em relação à RN-010-22, e o arquivo enviado segue o mesmo padrão.
- **RN-M010-03** — HEIC e outros formatos do aparelho são convertidos para JPG. O que não puder ser lido é recusado com explicação.
- **RN-M010-04** — A lista baixa só miniaturas. O cache de fotos fica só em memória, para que uma conta desativada não as veja depois.
- **RN-M010-05** — Falha no envio mantém a foto anterior e o formulário aberto.

## Critérios de aceite

- **CA-M010-01** — Produto criado de simulação no aplicativo tem custo idêntico, em todos os dígitos, ao criado no web.
- **CA-M010-02** — Uma foto de 12 MP em HEIC é salva e aparece no web, na orientação certa e sem localização nos metadados.
- **CA-M010-03** — Cair a rede durante o envio não deixa o produto sem foto.
- **CA-M010-04** — SKU `abc-1` é recusado se existir `ABC-1`, junto ao campo.
- **CA-M010-05** — Recalcular mostra antes e depois, e o preço só muda se a opção for marcada.
- **CA-M010-06** — Sem permissão de câmera, ainda é possível cadastrar com foto da galeria.
- **CA-M010-07** — Rolar 200 produtos com foto é fluido em aparelho intermediário.

## Pontos a confirmar

- Compartilhar foto e preço do produto com o cliente? **Proposta:** fora da primeira versão; é o candidato mais útil para a seguinte.
