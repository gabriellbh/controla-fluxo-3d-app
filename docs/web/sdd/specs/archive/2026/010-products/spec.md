# 010 — Catálogo de produtos

**Status:** `completed` · **Arquivada em:** 24/12/2026 · **Requisitos aprovados em:** 24/12/2026 · **Depende de:** 001 a 009 (arquivadas) · **Entrada:** [`docs/prompts/specs/010-products.md`](../../../../../prompts/specs/010-products.md)

## 1. Objetivo

Transformar simulações em produtos vendáveis, ou cadastrá-los à mão, preservando a formação do custo.

## 2. Escopo

**Inclui:** criação a partir de simulação ou manual; lista, detalhe, edição, cópia, ativação e exclusão; foto; categorias; recálculo e histórico de custos; produtos originados no detalhe da simulação.

**Não inclui**

| Item | Onde fica |
| --- | --- |
| Resumo das vendas no detalhe (parte do RF-010-07 da entrada) | 011 |
| Impedir a exclusão de produto com venda e oferecer inativação (parte do RF-010-11 e CA-010-06) | 011 |
| Vender o produto manual (parte do CA-010-02) e vendas antigas iguais após recálculo (parte do CA-010-05) | 011 |
| Produto inativo fora de novas vendas (RN-010-06) | 011; aqui só existe a situação |
| Mais de uma foto, estoque, variações | Fora desta versão |

**Relação com a [009](../009-simulation-history/spec.md):** esta spec entrega o que ela deixou para a 010: produtos originados no detalhe, aviso ao excluir a simulação e o CA-009-05 (aqui, CA-010-09). Nada do comportamento das simulações muda além disso e do botão de criar produto.

## 3. Pessoas e permissões

| Ação | Usuário ativo | Conta desativada ou excluída | Visitante |
| --- | --- | --- | --- |
| Listar e consultar produtos, histórico e categorias | Sim | Não | Não |
| Criar, editar, duplicar, ativar, inativar e excluir | Sim | Não | Não |
| Recalcular e informar custo | Sim | Não | Não |
| Ver, enviar e apagar fotos | Sim | Não | Não |
| Criar, renomear e excluir categorias | Sim | Não | Não |
| Alterar ou apagar um registro do histórico de custos | Não | Não | Não |

Não há papéis (D4). O bloqueio vale no banco e nos arquivos (D27). O histórico só some junto com o produto.

## 4. Termos

| Termo | Significado |
| --- | --- |
| Dados técnicos | Impressora, peças do lote, tempos, materiais e pesos, reserva de falhas e outros custos do lote. |
| Composição | Retrato do cálculo: parâmetros usados e cada componente do custo. |
| Produto com composição | Veio de simulação ou já foi recalculado. |
| Produto manual | O custo foi digitado. Pode ter dados técnicos, mas não tem composição. |
| Taxas do produto | Comissão, imposto, taxa fixa, forma de cobrança e unidades por pedido salvas nele. |

## 5. Dados

| Campo | Obrigatório | Validação |
| --- | --- | --- |
| Nome | Sim | 1 a 150 caracteres, sem espaços nas pontas |
| SKU | Não | Até 50 caracteres; único sem diferenciar maiúsculas nem espaços nas pontas |
| Descrição e observações | Não | Até 2.000 caracteres cada |
| Categoria | Não | Uma da lista, ou criada na hora |
| Foto | Não | JPG, PNG ou WebP de até 2 MB |
| Situação | Sim | Ativo ou inativo; inicia ativo |
| Custo unitário | Sim | Maior ou igual a zero, até 6 casas quando digitado; zero é aceito |
| Canal de referência | Sim | Canal ativo e configurado |
| Unidades por pedido | Não | Inteiro de 1 a 999.999; só aparece com taxa por pedido |
| Preço de venda padrão | Sim | Maior que zero, 2 casas |
| Preço sugerido | — | Só leitura; vem da simulação ou do recálculo |
| Simulação de origem | — | Só leitura |

**Dados técnicos** (seção opcional; ao ser incluída, os marcados são obrigatórios)

| Campo | Obrigatório | Validação |
| --- | --- | --- |
| Impressora | Sim | Impressora ativa |
| Peças do lote | Sim | Inteiro de 1 a 999.999 |
| Tempo de impressão | Sim | Maior que zero |
| Materiais | Ao menos um | Tipo, rolo opcional e peso, com os limites das simulações; soma dos pesos maior que zero |
| Preparação, acabamento e montagem | Não | Vazio é zero |
| Reserva de falhas | Sim | De 0 a menos de 100%; inicia com o valor das configurações |
| Outros custos do lote | Não | Maior ou igual a zero; vazio é zero |

**Categoria:** nome de 1 a 60 caracteres, único sem diferenciar maiúsculas.

## 6. Requisitos funcionais

### Criar

- **RF-010-01** — Criar a partir de simulação aprovada, com nome, descrição, custo, preço sugerido, canal, taxas, dados técnicos e composição dela. O preço padrão inicia com o preço sugerido.
- **RF-010-02** — Em simulação Em análise, oferecer "Aprovar e criar produto".
- **RF-010-03** — Uma simulação pode originar vários produtos. Avisar no formulário quando já existir algum, com link.
- **RF-010-04** — Criar manualmente, digitando o custo unitário. Os dados técnicos são opcionais.

### Gerenciar

- **RF-010-05** — Listar foto, nome, SKU, categoria, custo, preço, margem estimada e situação, com paginação. Ordenar por data, nome, custo e preço.
- **RF-010-06** — Buscar por nome ou SKU e filtrar por categoria, inclusive "Sem categoria", e situação. Tudo se combina e fica no endereço.
- **RF-010-07** — O detalhe mostra dados, foto, margem e lucro estimados, dados técnicos, composição quando houver, simulação de origem, histórico de custos e autoria.
- **RF-010-08** — Editar dados e preço, vendo lucro e margem antes de salvar.
- **RF-010-09** — Duplicar abre um produto não salvo, com " (cópia)" no nome, SKU em branco e a mesma foto. O histórico de custos não é copiado.
- **RF-010-10** — Ativar e inativar.
- **RF-010-11** — Excluir, com confirmação.
- **RF-010-12** — Enviar, trocar e remover a foto, com pré-visualização antes de salvar.
- **RF-010-13** — Criar, renomear e excluir categorias.

### Custo

- **RF-010-14** — Oferecer **Recalcular custo** em produto com dados técnicos.
- **RF-010-15** — O recálculo usa os cadastros atuais e mostra os parâmetros alterados e o custo, preço sugerido e margem antes e depois. Só grava após confirmação.
- **RF-010-16** — Pedir substituto para impressora, rolo ou canal arquivado antes de confirmar.
- **RF-010-17** — **Informar custo** permite digitar um novo custo em qualquer produto. Sem dados técnicos, é a única opção.
- **RF-010-18** — Em produto sem dados técnicos, avisar quando as taxas atuais do canal diferem das salvas e oferecer **Atualizar taxas do canal**.

### Nas simulações

- **RF-010-19** — O detalhe da simulação lista os produtos originados dela, com link.
- **RF-010-20** — Ao excluir uma simulação, a confirmação informa quantos produtos ela originou e que eles serão mantidos.

## 7. Regras

### Retrato

- **RN-010-01** — O produto guarda os próprios custos, taxas e parâmetros. Mudanças na simulação ou nos cadastros não o alteram.
- **RN-010-02** — Excluir a simulação de origem mantém o produto e a composição; só o vínculo some.
- **RN-010-03** — Impressora, tipo, rolo ou canal usado em produto não pode ser excluído, só arquivado.
- **RN-010-04** — O custo que vem da simulação tem a mesma precisão dela. Se ela mudar entre abrir o formulário e salvar, nada é gravado e a tela pede para recarregar.
- **RN-010-05** — "Aprovar e criar produto" só aprova ao salvar o produto, na mesma gravação. Desistir deixa a simulação Em análise.

### Margem e taxas

- **RN-010-06** — Lucro e margem estimados usam o custo, o preço padrão e as taxas do produto. Taxa por pedido sem unidades informadas considera 1.
- **RN-010-07** — Escolher outro canal traz as taxas atuais dele. Custo e preço sugerido não mudam até o recálculo.
- **RN-010-08** — Mudar as taxas no cadastro do canal não altera a margem do produto até recalcular ou usar "Atualizar taxas do canal".
- **RN-010-09** — Preço com prejuízo é avisado, sem impedir o salvamento.

### Recálculo

- **RN-010-10** — São atualizados: custo dos materiais, tarifa, valor, vida útil, potência e manutenção da impressora, valor da hora, taxas e embalagem do canal.
- **RN-010-11** — São mantidos: pesos, tempos, peças, reserva de falhas, outros custos, unidades por pedido, modo de preço, margem ou markup desejado e todo valor ajustado à mão.
- **RN-010-12** — Trocar o canal arquivado descarta as taxas ajustadas à mão do antigo. A margem desejada é mantida.
- **RN-010-13** — No primeiro recálculo de produto manual, a margem desejada é a do canal, e potência e embalagem são as sugeridas.
- **RN-010-14** — Parâmetro sem valor atual mantém o salvo, e a tela informa. Se não houver nenhum dos dois, a tela mostra o que falta e não permite confirmar.
- **RN-010-15** — Recalcular não altera o preço padrão. Aplicar o novo preço sugerido é uma escolha separada, desmarcada por padrão.
- **RN-010-16** — Recalcular um produto manual cria a composição dele.

### Custo informado e histórico

- **RN-010-17** — Informar o custo de um produto com composição a descarta, junto com o preço sugerido, após confirmação, porque eles deixam de corresponder ao custo. Os dados técnicos e as taxas permanecem.
- **RN-010-18** — Dados técnicos só são editáveis sem composição. Com ela, a tela explica que é preciso informar o custo ou criar o produto de outra simulação.
- **RN-010-19** — Toda mudança de custo registra valor anterior, novo, data, autor e motivo: manual ou recálculo. Criar não gera registro, nem um recálculo que chegue ao mesmo custo.
- **RN-010-20** — O custo inclui a embalagem quando vem de cálculo. No custo digitado, a tela orienta a incluí-la ou deixá-la para a venda.

### Fotos

- **RN-010-21** — Fotos só podem ser vistas por usuários ativos, inclusive pelo endereço direto do arquivo.
- **RN-010-22** — O limite de 2 MB vale para o arquivo escolhido. A foto é reduzida no navegador e salva em JPG, com uma miniatura. O original não é guardado; transparência vira fundo branco.
- **RN-010-23** — A foto nova só substitui a anterior depois de gravada no produto. Qualquer falha mantém a anterior.

### Categorias e gravação

- **RN-010-24** — Excluir uma categoria em uso informa quantos produtos ela tem e os deixa sem categoria.
- **RN-010-25** — Produto, materiais e histórico são gravados juntos ou nada é gravado. Alteração feita por outra pessoa não é sobrescrita.

## 8. Telas

| Tela | Endereço | Conteúdo |
| --- | --- | --- |
| Produtos | `/products` | Busca, filtros, tabela e "Novo produto" |
| Novo produto | `/products/new` | Cadastro manual |
| De simulação | `/products/new?simulation=:id` | Formulário preenchido; custo e dados técnicos só para leitura |
| Cópia | `/products/new?from=:id` | Formulário preenchido com o original |
| Detalhe | `/products/:id` | Dados, custo, histórico e ações |
| Edição | `/products/:id/edit` | Formulário |
| Categorias | `/products/categories` | Lista, nova, renomear e excluir |

"Produtos" e "Categorias" são abas da mesma área. Os quatro estados de tela, conflito, falta de rede, saída sem salvar e registro inexistente seguem a constituição §6.

| Situação | Conteúdo |
| --- | --- |
| Nenhum produto | "Nenhum produto cadastrado", com "Novo produto" e "Ver simulações" |
| Sem foto | Ícone neutro; o leitor de tela não o anuncia |
| Foto que não carrega | O mesmo ícone na lista; no detalhe, "Não foi possível carregar a foto." e "Tentar novamente" |
| Formato não aceito ou arquivo ilegível | "Use uma imagem JPG, PNG ou WebP." |
| Arquivo grande | "A imagem deve ter até 2 MB." |
| Falha no envio da foto | "Não foi possível enviar a foto. Nada foi salvo." O formulário continua preenchido |
| SKU repetido | No campo: "Já existe um produto com este SKU." |
| Simulação já usada | "Esta simulação já originou 2 produtos." e os links |
| Simulação alterada antes de salvar | "A simulação foi alterada. Recarregue para usar os valores atuais." |
| Simulação inexistente | "Registro não encontrado", com volta às simulações |
| Custo digitado | "Inclua a embalagem no custo ou informe-a em cada venda, nunca nos dois." |
| Prejuízo | "Com este preço, cada unidade dá prejuízo de R$ 1,20." |
| Taxas do canal diferentes | "As taxas do canal mudaram." e "Atualizar taxas do canal" |
| Recálculo sem diferença | "O custo já está atualizado."; confirmar fica desativado se o preço sugerido também não mudou |
| Item arquivado no recálculo | "Escolha um substituto para continuar." |
| Recalculado | "Custo recalculado." |
| Informar custo com composição | "A composição atual será descartada. O custo anterior continua no histórico." |
| Histórico vazio | "O custo não mudou desde a criação." |
| Excluir produto | Nome e "Esta ação não pode ser desfeita. A foto e o histórico de custos também serão excluídos." |
| Excluir categoria em uso | "3 produtos ficarão sem categoria." |

## 9. Requisitos não funcionais e critérios de aceite

- **RNF-010-01** — WCAG AA, uso completo por teclado e uso em 360 px, sem rolagem lateral da página.
- **RNF-010-02** — Nenhum valor passa por ponto flutuante (D34). Custo, preço e margem vêm só do motor (D50).
- **RNF-010-03** — Busca, filtros, ordenação e paginação acontecem no banco.
- **RNF-010-04** — A lista baixa só miniaturas, e a falha de uma não afeta as linhas.
- **RNF-010-05** — A CSP não é afrouxada.

**Critérios de aceite**

- **CA-010-01** — Produto criado de simulação recebe o custo com a mesma precisão e abre o link da origem.
- **CA-010-02** — Produto manual pode ser criado sem simulação e sem dados técnicos.
- **CA-010-03** — SKU `abc-1` é recusado se já existir `ABC-1`; vários produtos sem SKU são aceitos.
- **CA-010-04** — Mudar o preço do filamento não altera o produto até o recálculo confirmado. Cancelar o recálculo não grava nada.
- **CA-010-05** — Após recalcular, o custo anterior aparece no histórico, com autor e motivo, e o preço padrão continua igual se a opção de aplicá-lo não for marcada.
- **CA-010-06** — *Transferido para a 011.*
- **CA-010-07** — Arquivo acima de 2 MB ou em formato não aceito é recusado com explicação.
- **CA-010-08** — O endereço de uma foto não abre sem login nem com conta desativada.
- **CA-010-09** — Excluir a simulação de origem mantém o produto, o custo e a composição.
- **CA-010-10** — Abrir "Aprovar e criar produto" e desistir mantém a simulação Em análise; salvar a aprova.
- **CA-010-11** — Com a reserva alterada nas configurações, o recálculo mantém a reserva do produto. Comissão ajustada à mão também é mantida.
- **CA-010-12** — Produto com impressora arquivada só é recalculado após escolher outra.
- **CA-010-13** — Mudar a comissão do canal não altera a margem do produto manual até "Atualizar taxas do canal".
- **CA-010-14** — Se a gravação falhar ao trocar a foto, o produto continua com a anterior.
- **CA-010-15** — Informar o custo de um produto com composição registra o anterior, descarta a composição e libera os dados técnicos para edição.
- **CA-010-16** — Duas pessoas alteram o mesmo produto: a segunda recebe o aviso de conflito, e nada é sobrescrito.
- **CA-010-17** — O banco recusa toda operação de visitante e de conta desativada, e recusa a qualquer usuário gravar ou alterar o histórico diretamente.
- **CA-010-18** — Excluir uma categoria mantém seus produtos, sem categoria.
- **CA-010-19** — Excluir a cópia de um produto não apaga a foto do original.

## 10. Decisões confirmadas em 24/12/2026

1. Uma foto por produto, reduzida no navegador, com miniatura e sem guardar o original.
2. As taxas do canal ficam salvas no produto; sem dados técnicos, há "Atualizar taxas do canal".
3. "Aprovar e criar produto" só aprova ao salvar.
4. O recálculo mantém a margem desejada e atualiza a potência com a impressora.
5. Em produto manual com dados técnicos, tempos de trabalho vazios são zero e a reserva inicial vem das configurações.
6. A margem aparece na lista, sem ordenação por ela.
7. O que depende de vendas fica para a 011.

## 11. Detalhes incluídos ao escrever, aprovados em 24/12/2026

1. Informar o custo à mão descarta a composição (RN-010-17); com composição, os dados técnicos não são editáveis (RN-010-18).
2. Trocar o canal na edição muda as taxas, mas não o custo nem o preço sugerido (RN-010-07).
3. Os dados técnicos são uma seção completa ou ausente; a entrada os tratava como campos soltos (§5).
4. A cópia mantém o vínculo com a simulação de origem e leva a foto em arquivo próprio (RF-010-09).
5. Criar o produto não gera linha no histórico (RN-010-19).
6. Limites que a entrada não definia: SKU com 50 caracteres e categoria com 60.
7. Aplicar o novo preço sugerido vem desmarcado (RN-010-15).
8. Textos da §8.
