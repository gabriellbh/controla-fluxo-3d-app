# 008 — Nova simulação e resultado

**Status:** `completed` · **Arquivada em:** 24/12/2026 · **Requisitos confirmados em:** 24/12/2026 · **Depende de:** 001 a 007 (arquivadas) · **Entrada:** [`docs/prompts/specs/008-simulation.md`](../../../../../prompts/specs/008-simulation.md)

## 1. Objetivo

Informar os dados de uma impressão e ver, na hora, quanto ela custa e por quanto vender em cada canal. Salvar o resultado com os valores usados.

## 2. Escopo

**Inclui:** formulário de nova simulação, resultado em tempo real, teste de preço, comparação de canais, gravação do retrato, lista simples, detalhe e aprovação.

**Não inclui**

| Item | Onde fica |
| --- | --- |
| Fórmulas de custo e preço | Já feitas na 007; aqui só são usadas |
| Busca, filtros e comparação de simulações | 009 |
| Editar, duplicar, excluir e voltar para Em análise | 009 |
| Criar produto a partir da simulação | 010 |

**Diferenças em relação à entrada**

| Entrada | O que vale |
| --- | --- |
| RF-008-06 preserva todo valor ajustado | Ao trocar o canal, taxas e margem ajustadas são descartadas, com aviso (RN-008-08) |
| RF-008-19 pede duplicar e criar produto no detalhe | As ações aparecem na 009 e na 010. Nenhum botão sem função é exibido |
| A lista é só da 009 | Uma lista simples nasce aqui; a 009 a completa |

## 3. Pessoas e permissões

| Ação | Usuário ativo | Conta desativada ou excluída | Visitante |
| --- | --- | --- | --- |
| Listar e consultar simulações | Sim | Não | Não |
| Criar simulação | Sim | Não | Não |
| Aprovar simulação | Sim | Não | Não |
| Alterar valores de uma simulação salva | Não (009) | Não | Não |
| Excluir simulação | Não (009) | Não | Não |

Não há papéis (D4). O bloqueio vale no banco (D27).

## 4. Dados

| Campo | Obrigatório | Valor inicial | Regra |
| --- | --- | --- | --- |
| Nome da peça | Para salvar | Vazio | Até 150 caracteres. O cálculo funciona sem ele. |
| Descrição, observações | Não | Vazio | Até 2.000 caracteres cada. |
| Impressora | Sim | A padrão | Só não arquivadas. |
| Peças no lote | Sim | 1 | Inteiro de 1 a 999.999. |
| Materiais | Sim | Uma linha | Um ou mais. |
| — Tipo | Sim | Vazio | Tipos cadastrados. |
| — Origem do custo | Sim | Custo padrão | Custo padrão do tipo ou um rolo não arquivado dele. |
| — Peso (g) | Sim | Vazio | De 0 a 999.999,99; 2 casas; ao menos uma linha maior que zero. |
| Tempo de impressão | Sim | Vazio | Maior que zero, até 99.999 h 59 min. |
| Potência média (W) | Sim | Sugerida | Maior que zero, até 999.999,99; 2 casas. |
| Preparação, acabamento, montagem | Não | 0 | Até 99.999 h 59 min cada. |
| Embalagem por peça (R$) | Não | Sugerida pelo canal | De 0 a 999.999,99; 2 casas. |
| Outros custos do lote (R$) | Não | 0 | De 0 a 999.999,99; 2 casas. |
| Descrição dos outros custos | Não | Vazio | Até 200 caracteres. |
| Reserva para falhas (%) | Não | Sugerida pela configuração | De 0 a 99,99; 2 casas. |
| Canal | Sim | O padrão | Só não arquivados. |
| Comissão e imposto (%) | Sim | Sugeridos pelo canal | De 0 a 99,99 cada; 2 casas; soma menor que 100%. |
| Taxa fixa (R$) | Sim | Sugerida pelo canal | De 0 a 999.999,99; 2 casas. |
| Forma da taxa fixa | Com taxa maior que zero | Sugerida pelo canal | Por unidade ou por pedido. |
| Unidades por pedido | Com taxa por pedido | 1 | Inteiro de 1 a 999.999. |
| Modo de preço | Sim | Margem (D45) | Margem ou markup. |
| Margem (%) | No modo margem | Sugerida pelo canal | De 0 a 99,99; 2 casas; comissão + imposto + margem menor que 100%. |
| Markup (%) | No modo markup | Vazio | De 0 a 9.999,99; 2 casas. |

- "Não obrigatório" significa que o campo já começa com um valor e pode ficar em zero. Se for apagado, conta como "não informado", nunca como zero.
- **Campos ajustáveis:** potência, embalagem, reserva, comissão, imposto, taxa fixa, forma da taxa e margem.
- **Só pelo cadastro:** tarifa, valor e vida útil da impressora, manutenção, valor da hora e custo por kg.

## 5. Requisitos funcionais

### Preenchimento

- **RF-008-01** — Explicar junto ao peso: "Use o total do fatiador, com suportes, brim e purgas".
- **RF-008-02** — Adicionar e remover materiais, mostrando peso total e custo de cada linha.
- **RF-008-03** — Mostrar potência, consumo em kWh, tarifa e custo de energia.
- **RF-008-04** — Mostrar valor da impressora, vida útil, depreciação por hora e da impressão. Mostrar também a manutenção por hora e sua origem: da impressora ou geral.
- **RF-008-05** — Identificar valores ajustados manualmente e permitir voltar ao sugerido.
- **RF-008-06** — Trocar impressora, material ou canal atualiza os campos sugeridos e preserva os ajustados, exceto o da RN-008-08.
- **RF-008-07** — Se faltar um cadastro ou parâmetro, dizer qual é e oferecer atalho, em nova aba, sem perder o que foi digitado. Ao voltar, a pendência resolvida some.

### Resultado

- **RF-008-08** — Recalcular a cada alteração, sem botão Calcular.
- **RF-008-09** — Destacar custo total, custo unitário, preço mínimo, preço sugerido, lucro por peça e margem líquida.
- **RF-008-10** — Mostrar tabela com todos os componentes: valor do lote, valor por peça e participação.
- **RF-008-11** — Mostrar gráfico de distribuição com filamento, energia, depreciação, manutenção, mão de obra, embalagem, reserva para falhas e outros.
- **RF-008-12** — Mostrar também custo por grama, custo por hora, total de taxas e lucro do lote.
- **RF-008-13** — Alterar o modo de preço e a margem ou o markup junto ao resultado, com efeito imediato. É o único lugar da tela com esses campos.
- **RF-008-14** — Testar um preço digitado e ver taxas, lucro e margem dele, sem substituir o sugerido nem gravá-lo.
- **RF-008-15** — Com dados incompletos ou inválidos, substituir o resultado pela lista do que corrigir. Cada item leva ao campo ou ao cadastro. Não exibir zeros nem o último resultado como se fosse atual.
- **RF-008-20** — Informar junto ao preço sugerido, nos dois modos, que ele já inclui comissão, imposto e taxa fixa do canal.

### Comparação de canais

- **RF-008-16** — Comparar, para a mesma impressão, os canais configurados e não arquivados: custo unitário, preço mínimo, sugerido, taxas, lucro e margem.
- **RF-008-17** — Escolher um canal da comparação como o da simulação.

### Salvar e consultar

- **RF-008-18** — Salvar como **Em análise** ou **Aprovada**, com botões separados. Só as aprovadas geram produto (010).
- **RF-008-19** — Depois de salvar, abrir o detalhe, com "Nova simulação" e, se estiver Em análise, "Aprovar".
- **RF-008-21** — Listar as simulações com nome, data, situação, custo unitário e preço sugerido, das mais recentes para as mais antigas, com paginação.
- **RF-008-22** — O detalhe mostra dados informados, valores usados, resultado, tabela, gráfico, marca dos valores ajustados e autoria, somente a partir do que foi salvo.

## 6. Regras

- **RN-008-01** — Peso, tempos e outros custos são do lote; a embalagem é por peça.
- **RN-008-02** — A comparação usa taxas, margem e embalagem de cada canal. Uma embalagem ajustada vale para todos. O modo de preço é o atual e, no markup, o percentual é o mesmo.
- **RN-008-03** — Na comparação, taxas e margem ajustadas valem só para o canal selecionado.
- **RN-008-04** — Preço testado que gera prejuízo mostra alerta, mas não impede salvar.
- **RN-008-05** — Ao salvar, gravar um retrato completo: materiais e seus custos, impressora, potência, tarifa, manutenção e origem, valor da hora, reserva, embalagem, canal e taxas, modo de preço, campos ajustados, versão das regras e todos os resultados.
- **RN-008-06** — Se um cadastro mudar durante o preenchimento, a tela passa a usar o valor novo quando o consultar de novo. O que é salvo é exatamente o que a tela mostrava ao clicar.
- **RN-008-07** — Simulação e materiais são gravados juntos ou nada é gravado.
- **RN-008-08** — Trocar o canal, pelo campo ou pela comparação, descarta comissão, imposto, taxa fixa, forma e margem ajustadas e avisa. Potência, embalagem, reserva, markup, modo e unidades por pedido continuam.
- **RN-008-09** — A potência sugerida segue as regras da 004: a do tipo de maior peso total e, em empate, a maior; sem potência do tipo, a padrão da impressora.
- **RN-008-10** — A manutenção é a da impressora, se preenchida; senão, a geral. Zero é um valor.
- **RN-008-11** — O custo por kg do rolo inclui o frete.
- **RN-008-12** — O valor da hora só é exigido com tempo de trabalho.
- **RN-008-13** — Canal não configurado pode ser escolhido. As taxas começam vazias e podem ser informadas só nesta simulação.
- **RN-008-14** — O canal selecionado aparece na comparação com os valores da tela, mesmo não configurado, desde que estejam completos. Os outros não configurados não aparecem, e a tela informa quantos são.
- **RN-008-15** — As unidades por pedido valem para todos os canais com taxa por pedido da comparação.
- **RN-008-16** — Erro só no canal ou no preço mantém o custo visível e substitui apenas os preços. A comparação dos outros canais também continua.
- **RN-008-17** — Salvar exige nome e resultado completo, nas duas situações.
- **RN-008-18** — Depois de salva, só a situação pode mudar, de Em análise para Aprovada. Isso vale no banco até a 009 acrescentar a edição.
- **RN-008-19** — Mudar ou arquivar um cadastro não altera simulações salvas. Impressora, rolo, tipo ou canal usado em simulação não pode ser excluído.
- **RN-008-20** — O mesmo tipo ou rolo pode aparecer em mais de uma linha.

## 7. Telas

| Tela | Endereço | Conteúdo |
| --- | --- | --- |
| Simulações | `/simulations` | Tabela, paginação e "Nova simulação" |
| Nova simulação | `/simulations/new` | Formulário e resultado |
| Detalhe | `/simulations/:id` | Retrato, resultado, autoria e ações |

**Nova simulação**

- Seções expansíveis: Peça; Impressão; Energia e máquina; Trabalho e custos extras; Canal. "Energia e máquina" e "Trabalho e custos extras" começam fechadas, com um resumo no título.
- No desktop, o resultado fica ao lado e sempre visível. No celular, vem depois das seções, com um resumo fixo no rodapé: custo unitário, preço sugerido e "Ver resultado".
- Escolher um item da lista de correções abre a seção, se fechada, e leva o foco ao campo.
- A comparação e a distribuição ficam abaixo dos números principais.
- "Salvar em análise" e "Salvar como aprovada" ficam no fim do resultado.

### Situações

Conflito, falta de rede, saída sem salvar e registro inexistente seguem a constituição §6. Além deles:

| Situação | Conteúdo |
| --- | --- |
| Lista ou detalhe carregando / com erro | Skeleton / mensagem e "Tentar novamente" |
| Lista vazia | "Nenhuma simulação ainda" e "Nova simulação" |
| Formulário carregando cadastros / com erro | Skeleton / mensagem e "Tentar novamente"; o formulário não abre pela metade |
| Formulário recém-aberto, sem peso nem tempo | "Para calcular, informe:" e a lista, em tom neutro |
| Nenhuma impressora ativa | "Cadastre uma impressora para simular." e atalho |
| Sem impressora padrão / sem canal padrão | Campo vazio: "Escolha uma impressora" / "Escolha um canal" |
| Impressora sem valor ou vida útil | "A impressora está sem valor de aquisição." / "… sem vida útil." e "Editar impressora" |
| Sem potência sugerida | "Informe a potência média." e o campo vazio |
| Sem tarifa | "O valor do kWh não está configurado." e "Configurar energia" |
| Sem manutenção | "Nenhuma manutenção está configurada." e "Configurar manutenção" |
| Tempo de trabalho sem valor da hora | "O valor da hora de trabalho não está configurado." e "Configurar mão de obra" |
| Tipo sem custo padrão e sem rolo escolhido | "PLA está sem custo padrão. Escolha um rolo ou informe o custo." e "Editar tipo" |
| Canal não configurado | "Este canal não está configurado. Informe os valores ou configure o canal." e "Configurar canal" |
| Item escolhido arquivado ou excluído enquanto se preenchia | "A impressora escolhida não está mais disponível." (ou o rolo, tipo ou canal) |
| Valor ajustado | Marca "Ajustado" e "Voltar ao sugerido (75 W)" |
| Valor sem sugestão informado aqui | Marca "Informado nesta simulação" |
| Canal trocado com ajustes | "As taxas e a margem ajustadas foram trocadas pelas do canal Mercado Livre." |
| Campo vazio que pode ser zero | "Preencha este campo ou digite 0." |
| Todos os pesos em zero | "Informe o peso de ao menos um material." |
| Comissão e imposto somam 100% ou mais | "A soma de comissão e imposto deve ser menor que 100%." |
| Soma com a margem de 100% ou mais | "A soma de comissão, imposto e margem deve ser menor que 100%." |
| Preço sugerido | "Já inclui comissão, imposto e taxa fixa do canal." |
| Preço testado com prejuízo | "Este preço dá prejuízo de R$ 1,20 por peça." |
| Custo total zero | Participação `—` e "Sem custo para distribuir." |
| Outros canais fora da comparação | "2 canais não configurados não aparecem." e "Ver canais" |
| Salvar com pendência | Nada é enviado; o foco vai à lista de correções |
| Salvar sem nome | No campo: "Informe o nome para salvar." |
| Item excluído no momento de salvar | "Um item escolhido não existe mais." e os cadastros são consultados de novo |
| Salva | "Simulação salva." e o detalhe |
| Aprovada | "Simulação aprovada." |

### Formatos

Usa os formatos de `shared/lib/format`. Dinheiro aparece com 2 casas, também nos componentes; tarifa e valores por hora mantêm as casas do cadastro. O custo por grama do resultado usa 4 casas.

## 8. Requisitos não funcionais

- **RNF-008-01** — WCAG AA, uso completo por teclado e uso em tela de 360 px, sem rolagem lateral. O resumo fixo não cobre o campo em foco.
- **RNF-008-02** — Nenhum valor passa por ponto flutuante (D34). Custos e preços vêm só do motor (D50).
- **RNF-008-03** — O resultado aparece na mesma atualização da tela que o campo alterado, sem consulta ao banco.
- **RNF-008-04** — Leitores de tela recebem o custo unitário e o preço sugerido depois de uma pausa na digitação, não a cada tecla.
- **RNF-008-05** — O gráfico não depende só de cores: cada barra tem nome, valor e participação em texto.

## 9. Critérios de aceite

- **CA-008-01** — Preencher o exemplo da 007 mostra os mesmos resultados: lote de R$ 40,81, unidade de R$ 10,20, mínimo de R$ 17,76 e sugerido de R$ 28,40.
- **CA-008-02** — Adicionar um segundo material atualiza peso, custo, tabela e gráfico.
- **CA-008-03** — Mudar a margem atualiza preço e lucro, sem alterar o custo.
- **CA-008-04** — Comparar canais não exige redigitar os dados da impressão.
- **CA-008-05** — Potência ajustada permanece após trocar o material e pode voltar à sugerida.
- **CA-008-06** — Sem tarifa configurada, a tela indica a pendência em vez de usar zero.
- **CA-008-07** — A simulação salva reabre com os mesmos dados após atualizar o navegador.
- **CA-008-08** — Os componentes do gráfico somam o custo total.
- **CA-008-09** — O fluxo completo pode ser feito em tela de 360 px.
- **CA-008-10** — Trocar o canal pela comparação deixa o preço da simulação igual ao que a linha mostrava, mesmo com taxas ajustadas no canal anterior.
- **CA-008-11** — Configurar a tarifa na aba aberta pelo atalho e voltar resolve a pendência, com tudo o que foi digitado.
- **CA-008-12** — Mudar tarifa, preço do rolo, impressora e taxas não altera uma simulação salva. *(Conclui o CA-006-05.)*
- **CA-008-13** — Impressora com manutenção de R$ 0,30/h usa esse valor, não o geral de R$ 0,20/h, e a tela mostra a origem. *(Conclui o CA-006-06.)*
- **CA-008-14** — Impressora, rolo, tipo e canal usados em simulação não podem ser excluídos.
- **CA-008-15** — Se um material não puder ser gravado, a simulação também não é.
- **CA-008-16** — O banco recusa a alteração de um custo salvo, a inclusão de material em simulação já salva e total diferente da soma dos componentes.
- **CA-008-17** — Apagar um campo ajustável ou de trabalho aponta a falta; não calcula com zero.
- **CA-008-18** — Um rolo de 750 g que custou R$ 100,00, usado por inteiro, custa exatamente R$ 100,00.

## 10. Decisões confirmadas em 24/12/2026

1. Lista simples já nesta spec.
2. O detalhe oferece só aprovar e nova simulação.
3. Trocar o canal assume taxas e margem do novo canal.
4. Atalhos de cadastro abrem em nova aba.
5. Propostas da síntese: campos ajustáveis, comparação, erro só no preço, preço testado não salvo, markup inicial vazio, gráfico sem biblioteca, gravação e limites.

## 11. Detalhes incluídos ao escrever, a conferir na aprovação

1. A origem do custo começa em "Custo padrão"; o rolo é uma escolha.
2. Tempo de trabalho e outros custos apagados pedem o valor ou 0 (§4).
3. Aprovar não pede confirmação. Desfazer a aprovação só chega na 009.
4. As seções "Energia e máquina" e "Trabalho e custos extras" começam fechadas.
5. Textos da §7.

Não há pendência de requisito.
