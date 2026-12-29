# 008 — Nova simulação e resultado

**Status:** `completed` · **Arquivada em:** 29/12/2026 · **Aprovada em:** 28/12/2026 · **Depende de:** 004, 005, 006 e 007 · **Entrada:** [M008](../../../../../prompts/008-simulation.md) · **Web:** [008](../../../../../web/sdd/specs/archive/2026/008-simulation/spec.md)

## 1. Objetivo

Ao lado da impressora, informar o que o fatiador mostrou e ver na hora quanto a peça custa e por quanto vender. Salvar o resultado com os valores usados.

## 2. Escopo

**Inclui:** formulário, resultado em tempo real, teste de preço, comparação de canais, rascunho no aparelho, gravação, lista simples, detalhe e aprovação. Simulações passa a ser a primeira aba.

**Não inclui**

| Item | Onde fica |
| --- | --- |
| Busca, filtros, ordenação, edição, cópia, exclusão, volta para Em análise e comparação de simulações | M009 |
| "Comparar canais" no detalhe, que o design mostra | M009: escolher um canal ali é editar |
| Criar produto | M010 |

Nenhum botão sem função é exibido. Toda conta ativa pode tudo aqui.

## 3. Dados

Campos, limites e valores iniciais da [§4 da 008 do web](../../../../../web/sdd/specs/archive/2026/008-simulation/spec.md#4-dados), sem mudança. Os pontos que mais pesam:

- **Ajustáveis**, os únicos que o banco aceita marcar: potência, embalagem, reserva, comissão, imposto, taxa fixa, forma da taxa e margem.
- **Só pelo cadastro:** tarifa, valor e vida útil da impressora, manutenção, valor da hora e custo por kg.
- Campo não obrigatório começa em zero. Apagado, é "não informado", nunca zero.
- Valor sugerido não entra no formulário: só o ajuste é guardado (D56).

## 4. Requisitos funcionais

### Preenchimento

- **RF-M008-01** — Cinco seções que abrem e fecham: Peça, Impressão, Energia e máquina, Trabalho e extras e Canal. Fechada, cada uma resume o conteúdo ou avisa que há campo para corrigir.
- **RF-M008-02** — Abrir em Impressão, com impressora e canal padrão escolhidos. Ordem: material e peso, tempo, peças no lote, impressora.
- **RF-M008-03** — Material em folha inferior, com busca por tipo, marca ou cor: primeiro o tipo, depois um rolo ou o custo padrão, com o custo por grama de cada opção e "Cadastrar novo rolo". Dá para adicionar e remover materiais; com mais de um, aparece o peso total.
- **RF-M008-04** — Campo ajustável mostra a origem da sugestão. Alterado, recebe "Ajustado" e "Voltar ao sugerido (75 W)". Sem sugestão, "Informado nesta simulação".
- **RF-M008-05** — Trocar o canal descarta taxas e margem ajustadas, com aviso e "Desfazer", que restaura o canal e os ajustes.
- **RF-M008-06** — Pendência de cadastro abre o formulário correspondente por cima, no campo que falta. Ao voltar, o digitado continua e o resultado recalcula.
- **RF-M008-15** — Energia e máquina mostra, só para leitura, tarifa, consumo, custo de energia, depreciação e manutenção com a origem. Tarifa e dados da impressora têm atalho para o cadastro.

### Resultado

- **RF-M008-07** — Resumo fixo no rodapé, com custo por peça e preço sugerido a cada alteração. Compacto com o teclado aberto, sem cobrir o campo.
- **RF-M008-08** — Expandido em folha: sugerido, modo e percentual editáveis, régua com custo, mínimo e sugerido, "Dá para descontar até", taxas, lucro por peça e do lote, margem, composição com barras, custo por grama e por hora.
- **RF-M008-09** — Com dado faltando ou inválido, o resumo mostra quantos, e a folha traz a lista. Tocar leva ao campo ou ao cadastro. Erro só no canal ou no preço mantém o custo visível.
- **RF-M008-10** — Testar um preço e ver taxas, lucro e margem, com atalhos para o mínimo e o sugerido. Não altera a simulação nem é gravado. Existe também no detalhe, com os valores salvos.
- **RF-M008-11** — Comparar canais em tela própria: o escolhido primeiro, os outros por nome. Tocar em um o escolhe, como na RF-M008-05.

### Salvar e consultar

- **RF-M008-12** — Salvar como **Em análise** ou **Aprovada**. Sem nome, pedir em diálogo e continuar o salvamento. Com fonte acima de 140%, um botão "Salvar" abre a escolha.
- **RF-M008-13** — Depois de salvar, abrir o detalhe, com "Nova simulação" e, se em análise, "Aprovar", sem confirmação.
- **RF-M008-14** — Guardar o rascunho durante o preenchimento. "Nova simulação" com rascunho oferece "Continuar o rascunho" ou "Começar do zero". Sair oferece "Guardar rascunho", "Descartar" e "Continuar editando".
- **RF-M008-16** — Lista com nome, data, canal, peças, custo por peça, margem, preço sugerido e situação, das mais recentes para as mais antigas.
- **RF-M008-17** — Detalhe com resultado, composição, dados informados, valores usados com os ajustes marcados, observações e autoria, só do que foi salvo.

## 5. Regras

Do web, sem mudança: RN-008-01 a RN-008-17, RN-008-19 e RN-008-20. Próprias:

- **RN-M008-01** — O que é gravado é exatamente o que estava na tela ao tocar em salvar.
- **RN-M008-02** — A soma da composição exibida não é ajustada para dar 100%.
- **RN-M008-03** — O leitor de tela anuncia custo e preço um segundo depois da última alteração, não a cada tecla.
- **RN-M008-04** — Os cadastros são relidos ao voltar de um atalho, ao mudar um deles dentro do aplicativo e quando a gravação aponta item inexistente. Voltar do segundo plano **não** relê (RN-M003-02).
- **RN-M008-05** — Só há um rascunho de simulação por conta. Começar do zero apaga o anterior.
- **RN-M008-06** — O rascunho guarda o que foi digitado e escolhido, não as sugestões nem o resultado. Ao retomar, item que sumiu ou foi arquivado vira pendência.
- **RN-M008-07** — O material inicial é o da última simulação salva por qualquer pessoa, com o mesmo rolo, se tipo e rolo ainda estiverem disponíveis. Se só o rolo não estiver, vale o custo padrão do tipo. Sem simulação, o campo começa vazio.

## 6. Telas

| Tela | Rota | Design |
| --- | --- | --- |
| Lista | `/simulations` | [Simulacoes](../../../../../design-controla-fluxo-3d/telas/2-simulacoes/Simulacoes.png), sem busca, filtros nem comparação |
| Nova | `/simulations/new` | [NovaSimulacao](../../../../../design-controla-fluxo-3d/telas/1-principais/NovaSimulacao.png), [Teclado](../../../../../design-controla-fluxo-3d/telas/1-principais/NovaSimulacaoTeclado.png), [Resultado](../../../../../design-controla-fluxo-3d/telas/1-principais/NovaSimulacaoResultado.png), [Falta](../../../../../design-controla-fluxo-3d/telas/1-principais/NovaSimulacaoFalta.png), [Ajustado](../../../../../design-controla-fluxo-3d/telas/1-principais/NovaSimulacaoAjustado.png), [Material](../../../../../design-controla-fluxo-3d/telas/2-simulacoes/SimulacaoMaterial.png), [Salvar](../../../../../design-controla-fluxo-3d/telas/2-simulacoes/SimulacaoSalvar.png) |
| Comparar canais, Testar um preço | sobre a atual, sem rota própria | [Canais](../../../../../design-controla-fluxo-3d/telas/2-simulacoes/SimulacaoCanais.png), [TestarPreco](../../../../../design-controla-fluxo-3d/telas/2-simulacoes/SimulacaoTestarPreco.png) |
| Detalhe | `/simulations/:id` | [Em análise](../../../../../design-controla-fluxo-3d/telas/2-simulacoes/SimulacaoDetalheAnalise.png), [Aprovada](../../../../../design-controla-fluxo-3d/telas/2-simulacoes/SimulacaoDetalhe.png), sem Editar, menu nem produto |
| Rascunho | folha e diálogo | [Retomar](../../../../../design-controla-fluxo-3d/telas/7-acesso-e-estados/RascunhoRetomar.png), [Sair](../../../../../design-controla-fluxo-3d/telas/7-acesso-e-estados/RascunhoSair.png) |

**Diferença em relação ao design:** a imagem do campo ajustado mostra tarifa e depreciação editáveis. Aqui são só leitura (RF-M008-15): o web não as ajusta, e o banco recusa a marca.

### Mensagens

Valem as da [§7 da 008 do web](../../../../../web/sdd/specs/archive/2026/008-simulation/spec.md#situações), com os atalhos "Abrir Energia", "Abrir impressora" e semelhantes, do design. Próprias:

| Situação | Conteúdo |
| --- | --- |
| Dados faltando, na folha | "Faltam 2 dados" e "O preço aparece assim que estes dados forem informados. O que você digitou continua aqui." |
| Canal trocado com ajustes | "As taxas e a margem ajustadas foram trocadas pelas do canal Mercado Livre." e "Desfazer" |
| Sem nome ao salvar | "Dê um nome para salvar", o campo, "Salvar" e "Cancelar" |
| Rascunho encontrado | "Você tem um rascunho", o nome ou "Sem nome", quando foi guardado, materiais e tempo |
| Falha ao guardar o rascunho | Nenhuma mensagem durante o preenchimento; ao sair, "Não foi possível guardar o rascunho." e o formulário continua aberto |
| Releitura dos cadastros falhou | "Não foi possível atualizar os cadastros. Os valores podem estar desatualizados." e "Tentar novamente" |
| Resultado desconhecido | O diálogo da 003, com "Conferir na lista"; o rascunho é mantido |
| Lista vazia | "Nenhuma simulação ainda" e "Nova simulação" |
| Regras mais novas, no detalhe | consulta normal, sem aviso; o bloqueio é da edição (M009) |

## 7. Critérios de aceite

- **CA-M008-01** — O exemplo da 007 mostra R$ 10,20, R$ 17,76, R$ 28,40, R$ 9,68, R$ 8,52 e 29,99%.
- **CA-M008-02** — A mesma simulação feita no web e no aplicativo grava todas as colunas iguais, exceto identificador, versão, datas e autoria.
- **CA-M008-03** — Com impressora, canal e uma simulação anterior, chegar ao preço exige informar só peso e tempo.
- **CA-M008-04** — Sem tarifa, aparece a pendência, nunca zero.
- **CA-M008-05** — Mudar a tarifa pelo atalho e voltar atualiza o resultado sem perder o digitado. *Conclui o CA-M006-06.*
- **CA-M008-06** — Trocar o canal com comissão ajustada avisa, e desfazer restaura.
- **CA-M008-07** — A simulação salva abre no web com a composição, os ajustes marcados e o autor.
- **CA-M008-08** — O fluxo completo funciona em 360 px com a fonte em 200%.
- **CA-M008-09** — O sistema encerra o aplicativo com a simulação aberta, e o rascunho é oferecido na volta (CA-M003-05).
- **CA-M008-10** — Completar a A1 Mini a partir da simulação devolve o resultado sem perder o digitado.
- **CA-M008-11** — 750 g de um rolo de 750 g com total de R$ 100,00 custam exatamente R$ 100,00.
- **CA-M008-12** — Potência ajustada continua após trocar o material e pode voltar à sugerida.
- **CA-M008-13** — Escolher um canal na comparação deixa o preço igual ao da linha, mesmo com taxas ajustadas no anterior.
- **CA-M008-14** — Mudar um cadastro no instante do envio não altera o que é gravado.
- **CA-M008-15** — Salvar, descartar e sair da conta apagam o rascunho; falha ao salvar, não.

## 8. Pontos confirmados em 28/12/2026

1. **Tarifa e depreciação.** O design as mostra editáveis; as regras e o banco, não. São só leitura, com atalho.
2. **Material inicial.** Vale a RN-M008-07, própria do aplicativo; no web, o campo começa vazio.
3. **"Comparar canais" no detalhe.** Fica para a M009, que permite editar.

Não há pendência de requisito.
