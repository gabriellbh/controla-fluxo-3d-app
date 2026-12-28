# 009 — Histórico e comparação de simulações

**Status:** `completed` · **Arquivada em:** 24/12/2026 · **Requisitos confirmados em:** 24/12/2026 · **Depende de:** 001 a 008 (arquivadas) · **Entrada:** [`docs/prompts/specs/009-simulation-history.md`](../../../../../prompts/specs/009-simulation-history.md)

## 1. Objetivo

Consultar, corrigir, reaproveitar e comparar simulações sem que o tempo ou a mudança de um cadastro altere os valores salvos.

## 2. Escopo

**Inclui:** busca, filtros e ordenação da lista; edição; atualização de parâmetros; duplicação; exclusão; volta para Em análise; comparação de 2 a 4 simulações.

**Não inclui**

| Item | Onde fica |
| --- | --- |
| Produtos originados no detalhe (parte do RF-009-03) | 010 |
| Aviso de produtos originados ao excluir (parte do RF-009-09) | 010 |
| Excluir a origem mantém produto e vendas (CA-009-05) e efeito em produtos e vendas (RN-009-04) | 010 e 011 |
| Histórico de versões de uma simulação | Fora desta versão; Duplicar preserva a original |
| Exportar a lista ou a comparação | Fora desta versão |

**Relação com a [008](../008-simulation/spec.md)**

| Da 008 | Nesta spec |
| --- | --- |
| Campos, limites, pendências e cálculo do formulário (§4 a §7) | Continuam valendo na criação, na edição e na cópia, com as diferenças da §6 |
| RN-008-18 e D55: depois de salva, só a situação muda, e só para Aprovada | **Substituídas** pelas RF-009-04, RF-009-07 e RN-009-15 |
| RF-008-21: lista simples | **Substituída** pelas RF-009-01 e RF-009-02 |
| RN-008-19: mudar cadastro não altera simulação; cadastro usado não pode ser excluído | Reafirmada na RN-009-01 |

## 3. Pessoas e permissões

| Ação | Usuário ativo | Conta desativada ou excluída | Visitante |
| --- | --- | --- | --- |
| Listar, consultar e comparar | Sim | Não | Não |
| Criar e duplicar | Sim | Não | Não |
| Editar | Sim | Não | Não |
| Aprovar e voltar para Em análise | Sim | Não | Não |
| Excluir | Sim | Não | Não |

Não há papéis (D4). O bloqueio vale no banco (D27).

## 4. Termos

| Termo | Significado |
| --- | --- |
| Valor salvo | O que está no retrato da simulação. |
| Valor atual | O que está no cadastro ou na configuração agora. |
| Item | Impressora, tipo de material, rolo ou canal. |
| Dado do cálculo | Tudo o que o formulário tem, exceto nome, descrição, observações e descrição dos outros custos. |

## 5. Requisitos funcionais

### Lista

- **RF-009-01** — Listar nome, data, impressora, canal, peças, custo unitário, preço sugerido, margem líquida e situação, das mais recentes para as mais antigas, com paginação. Permitir ordenar por data, nome, custo unitário, preço sugerido e margem.
- **RF-009-02** — Buscar por nome e filtrar por período, situação, impressora, tipo de material e canal. Os filtros se combinam e ficam no endereço.
- **RF-009-03** — O detalhe continua a mostrar dados informados, valores usados, resultado, gráfico e autoria, só a partir do que foi salvo.

### Editar

- **RF-009-04** — Editar qualquer simulação, em qualquer situação. O formulário abre com os valores salvos.
- **RF-009-05** — Na edição e na cópia, avisar quando os valores atuais diferem dos usados ou quando um item foi arquivado, e oferecer **Atualizar parâmetros**.
- **RF-009-06** — Antes de atualizar, mostrar cada valor anterior e novo e o efeito no custo unitário e no preço sugerido. Confirmar aplica ao formulário; só salvar grava. Cancelar não muda nada.
- **RF-009-07** — No detalhe, alternar entre Em análise e Aprovada.

### Duplicar e excluir

- **RF-009-08** — Duplicar abre uma nova simulação não salva, com os textos e valores salvos da original e " (cópia)" no fim do nome. Oferece atualizar os parâmetros e salvar como na 008: em análise ou aprovada.
- **RF-009-09** — Excluir, com confirmação.

### Comparar

- **RF-009-10** — Selecionar de 2 a 4 simulações na lista e comparar lado a lado: peças, peso e tempo do lote, cada componente por peça, custo unitário, preço mínimo, preço sugerido, lucro por peça e margem líquida.
- **RF-009-11** — Destacar o menor custo unitário e a maior margem e mostrar, em cada valor, a diferença para a primeira selecionada.

## 6. Regras

### Valores salvos

- **RN-009-01** — Mudar ou arquivar um cadastro ou configuração nunca altera uma simulação salva. Item usado em simulação não pode ser excluído.
- **RN-009-02** — Editar um campo mantém os demais valores salvos. Trocar impressora, tipo, rolo ou canal busca os valores atuais **só** do item trocado. Um material adicionado usa os valores atuais dele.
- **RN-009-03** — Escolher de novo o item original, antes de salvar, recupera os valores salvos dele. No canal, isso inclui taxas e margem que estavam ajustadas.
- **RN-009-04** — Se nenhum dado do cálculo difere do salvo, todos os números e a versão das regras são mantidos, sem recalcular. Vale também para a cópia.
- **RN-009-05** — Com algum dado do cálculo alterado, o resultado é recalculado pelas regras de cálculo atuais, e a versão delas é registrada. Simulações não editadas mantêm a versão antiga.
- **RN-009-06** — Um valor necessário que a simulação não salvou usa o atual. Exemplos: valor da hora em simulação sem tempo de trabalho; margem do canal ao passar de markup para margem.

### Trocas

- **RN-009-07** — Trocar a impressora busca valor, vida útil, potência sugerida e manutenção dela. Se ela não tem manutenção própria, vale a geral salva; se a salva era da impressora anterior, vale a geral atual.
- **RN-009-08** — Se os tipos de material deixam de ser os salvos, por troca, inclusão ou remoção, e a potência não foi ajustada, ela passa à sugerida atual da impressora, pela regra da RN-008-09. Mudar só o peso não muda a potência salva.
- **RN-009-09** — Na RN-009-08, impressora arquivada não tem sugestão atual: a potência salva continua, e a tela pede para conferi-la.
- **RN-009-10** — Trocar o canal busca taxas, margem e embalagem dele e descarta taxas e margem ajustadas, com o aviso da RN-008-08. Embalagem ajustada continua.
- **RN-009-11** — "Voltar ao sugerido" leva ao valor salvo, se ele era a sugestão, ou ao atual, se o campo já estava ajustado ao salvar. Sem valor atual, a opção não aparece.
- **RN-009-12** — Na comparação de canais do formulário, o canal selecionado usa os valores da tela; os outros usam os atuais. O custo da impressão é o da tela.

### Situação e gravação

- **RN-009-13** — Editar não muda a situação: uma simulação aprovada continua aprovada.
- **RN-009-14** — Simulação e materiais são alterados juntos ou nada é alterado. Alteração feita por outra pessoa não é sobrescrita.
- **RN-009-15** — No banco, materiais só podem ser gravados junto com a simulação deles. Os limites e a conferência da soma dos componentes valem também na edição.
- **RN-009-16** — Editar ou excluir uma simulação não altera nem exclui cadastros nem outras simulações.

### Itens arquivados e atualização de parâmetros

- **RN-009-17** — Item arquivado continua legível e pode ser salvo na edição e na cópia. Ele aparece na escolha só enquanto é o item salvo daquela simulação, com a marca "arquivado".
- **RN-009-18** — O aviso compara só o que entra no cálculo da simulação. Não contam: campo ajustado, valor da hora sem tempo de trabalho e margem no modo markup. Mudança só de nome não gera aviso; o nome novo é copiado ao atualizar.
- **RN-009-19** — Atualizar troca todos os parâmetros diferentes de uma vez. Dados digitados e campos ajustados não mudam.
- **RN-009-20** — Para cada item arquivado, é preciso escolher um substituto antes de confirmar. No rolo, pode ser outro rolo do tipo ou o custo padrão. Trocar o canal assim segue a RN-009-10.
- **RN-009-21** — Parâmetro sem valor atual mantém o salvo, e a tela informa.

### Lista e comparação

- **RN-009-22** — O período usa a data de criação no fuso de São Paulo e inclui os dois dias. Pode ter só início ou só fim.
- **RN-009-23** — O filtro de tipo encontra a simulação que tenha ao menos um material daquele tipo, e ela aparece uma única vez.
- **RN-009-24** — Os filtros oferecem também impressoras e canais arquivados. A lista mostra os nomes salvos na simulação.
- **RN-009-25** — A seleção é mantida ao mudar de página, filtro ou ordem e é perdida ao sair da lista. A primeira selecionada é a referência.
- **RN-009-26** — A comparação lê só valores salvos. O componente por peça é o do lote dividido pelas peças.
- **RN-009-27** — Em empate, todas as empatadas recebem o destaque. Se todas são iguais, não há destaque. Margem não aplicável é `—` e não concorre.
- **RN-009-28** — O nome da cópia respeita 150 caracteres: o original é cortado para caber " (cópia)".

## 7. Telas

| Tela | Endereço | Conteúdo |
| --- | --- | --- |
| Simulações | `/simulations` | Busca, filtros, tabela, seleção e "Nova simulação" |
| Nova simulação | `/simulations/new` | Sem mudança |
| Cópia | `/simulations/new?from=:id` | Formulário preenchido com a original |
| Detalhe | `/simulations/:id` | O da 008, com Editar, Duplicar, situação e Excluir |
| Edição | `/simulations/:id/edit` | O formulário da 008, com "Salvar alterações" |
| Comparação | `/simulations/compare?ids=…` | Tabela lado a lado, na ordem da seleção |

- **Lista no celular:** cartões, com a seleção em cada um. A barra "2 selecionadas", "Comparar" e "Limpar seleção" aparece com a primeira seleção.
- **Comparação no celular:** a tabela rola dentro da própria área, com os nomes das linhas fixos. A página não rola para o lado.
- **Diferenças:** com sinal e na unidade da linha: `+R$ 1,20`, `−35 g`, `+2,50 p.p.` na margem. A primeira coluna leva "Referência".

### Situações

Os quatro estados de tela, conflito, falta de rede, saída sem salvar e registro inexistente seguem a constituição §6. As pendências do formulário seguem a 008 §7. Além deles:

| Situação | Conteúdo |
| --- | --- |
| Filtros sem resultado | "Nenhum resultado para os filtros" e "Limpar filtros" |
| Início do período depois do fim | "A data inicial deve ser até a data final."; a lista não é consultada |
| Uma simulação selecionada | "Comparar" desativado e "Selecione ao menos 2." |
| Quatro selecionadas | As outras caixas ficam desativadas e "Limite de 4 simulações." |
| Comparação com menos de 2 ou mais de 4 no endereço | "Escolha de 2 a 4 simulações para comparar." e "Ver simulações" |
| Alguma da comparação não existe mais | "1 simulação não existe mais." e as outras, se restarem 2; senão, a mensagem anterior |
| Valores atuais diferentes | "Os cadastros mudaram desde que esta simulação foi salva." e "Atualizar parâmetros" |
| Item arquivado | "A impressora A1 Mini foi arquivada." (ou o rolo ou canal) e "Atualizar parâmetros" |
| Item arquivado sem substituto escolhido | "Escolha um substituto para continuar."; confirmar fica desativado e o efeito não é mostrado |
| Parâmetro sem valor atual | "Sem valor atual. O valor salvo será mantido." |
| Formulário com pendência ao atualizar | Mostra os valores anteriores e novos; no lugar do efeito, "Corrija as pendências para ver o efeito." |
| Parâmetros aplicados | "Parâmetros atualizados. Salve para gravar." |
| Tipo trocado com impressora arquivada | "Confira a potência: a impressora está arquivada e não tem sugestão atual." |
| Edição salva | "Alterações salvas." e o detalhe |
| Cópia de simulação que não existe mais | "Registro não encontrado", com volta à lista |
| Voltar para Em análise | "A simulação voltou para Em análise."; sem confirmação, como aprovar |
| Excluir | Pede confirmação com o nome e "Esta ação não pode ser desfeita." |
| Excluída | "Simulação excluída." e a lista |

## 8. Requisitos não funcionais

- **RNF-009-01** — WCAG AA, uso completo por teclado e uso em 360 px, sem rolagem lateral da página.
- **RNF-009-02** — Nenhum valor passa por ponto flutuante (D34). Custos e preços vêm só do motor (D50).
- **RNF-009-03** — Busca, filtros, ordenação e paginação acontecem no banco.
- **RNF-009-04** — Destaques e diferenças não dependem só de cor: há texto para cada um.
- **RNF-009-05** — A caixa de seleção informa o nome da simulação ao leitor de tela, e a contagem de selecionadas é anunciada.

## 9. Critérios de aceite

- **CA-009-01** — Após mudar preço do rolo, kWh e taxas, os resultados salvos permanecem idênticos.
- **CA-009-02** — Corrigir só o nome de uma simulação antiga não muda nenhum valor, nem a versão das regras.
- **CA-009-03** — Atualizar parâmetros mostra antes e depois; cancelar não grava nada nem muda o formulário.
- **CA-009-04** — Editar a cópia não altera a original.
- **CA-009-05** — *Transferido para a 010.*
- **CA-009-06** — Três simulações podem ser comparadas lado a lado.
- **CA-009-07** — Os filtros combinados retornam só os registros que atendem a todos.
- **CA-009-08** — Com o kWh alterado no cadastro, mudar só o peso recalcula com o kWh salvo.
- **CA-009-09** — Trocar o rolo busca o custo do novo rolo e mantém tarifa, impressora e taxas salvas. Voltar ao rolo original recupera o custo salvo.
- **CA-009-10** — Trocar PLA por ABS atualiza a potência não ajustada e mantém a ajustada.
- **CA-009-11** — Confirmar a atualização e sair sem salvar deixa a simulação como estava.
- **CA-009-12** — Atualizar parâmetros mantém a comissão ajustada à mão.
- **CA-009-13** — Simulação com impressora arquivada pode ter o nome e o peso alterados e salvos. Atualizar parâmetros exige outra impressora.
- **CA-009-14** — Editar uma aprovada a mantém aprovada, e ela pode voltar para Em análise.
- **CA-009-15** — Duas pessoas editam a mesma simulação: a segunda a salvar recebe o aviso de conflito, e nada é sobrescrito.
- **CA-009-16** — Se um material não puder ser gravado na edição, a simulação continua como estava.
- **CA-009-17** — O banco recusa edição e exclusão por visitante e conta desativada, e material gravado fora da edição da simulação.
- **CA-009-18** — Simulação criada às 23h30 em São Paulo aparece no filtro daquele dia, e não no do dia seguinte.
- **CA-009-19** — Simulação com dois materiais do mesmo tipo aparece uma vez no filtro por esse tipo, e o total da lista a conta uma vez.
- **CA-009-20** — Selecionar uma simulação na página 1 e outra na página 2 permite compará-las, e recarregar a comparação mantém o resultado.
- **CA-009-21** — Excluir pede confirmação; a simulação some da lista, e os cadastros usados continuam.

## 10. Decisões confirmadas em 24/12/2026

1. Editar uma simulação aprovada a mantém aprovada.
2. Trocar o tipo de material atualiza a potência sugerida, se não ajustada.
3. Atualizar parâmetros troca tudo de uma vez no formulário; só salvar grava.
4. Produtos originados ficam para a 010.
5. As propostas da síntese: edição só de textos sem recálculo, volta ao sugerido e ao item original, itens arquivados, valor não salvo, período, filtros com arquivados, ordenação, seleção, endereço da comparação e empates.
6. O banco passa a aceitar edição e exclusão por usuários ativos. Aceita-se que um deles, fora da tela, possa gravar resultados próprios, como já pode ao criar.

## 11. Detalhes incluídos ao escrever, aprovados em 24/12/2026

1. Incluir ou remover um material de outro tipo também atualiza a potência não ajustada, não só a troca (RN-009-08).
2. Com a impressora arquivada, a potência salva continua, com aviso (RN-009-09).
3. Parâmetro sem valor atual mantém o salvo ao atualizar (RN-009-21).
4. Mudança só de nome de um cadastro não gera aviso (RN-009-18).
5. A cópia pode ser salva direto como aprovada, como uma simulação nova (RF-009-08).
6. Se todas as comparadas são iguais, não há destaque (RN-009-27).
7. Textos da §7.

Não há pendência de requisito.
