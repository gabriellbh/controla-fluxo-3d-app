# M008 — Nova simulação e resultado

**Depende de:** M004, M005, M006, M007. **Web:** 008. **Decisões:** DM8.

## Objetivo

Ao lado da impressora, informar o que o fatiador mostrou e ver na hora quanto custa e por quanto vender.

## Regras do web que valem

Campos e limites da §4 e RN-008-01 a RN-008-17, RN-008-19 e RN-008-20. RF-008-01 a RF-008-20 valem no conteúdo; a forma está abaixo. Como na D56, valor sugerido não entra no formulário: só o ajuste é guardado.

## Requisitos funcionais

### Preenchimento

- **RF-M008-01** — Seções que abrem e fecham: Peça, Impressão, Energia e máquina, Trabalho e extras e Canal. Fechada, cada uma resume seu conteúdo e mostra se tem erro.
- **RF-M008-02** — Abrir em Impressão, com impressora e canal padrão escolhidos. Peso e tempo são os primeiros campos.
- **RF-M008-03** — Cada material é escolhido em folha inferior, com busca: primeiro o tipo, depois um rolo ou o custo padrão, com o custo por grama de cada opção.
- **RF-M008-04** — Campo sugerido mostra a origem. Alterado, recebe "Ajustado" e a ação de voltar ao sugerido.
- **RF-M008-05** — Trocar o canal descarta as taxas e a margem ajustadas, com aviso que permite desfazer (RN-008-08).
- **RF-M008-06** — Pendência de cadastro abre o formulário correspondente por cima, no campo que falta. Ao voltar, o digitado continua e o resultado recalcula.

### Resultado

- **RF-M008-07** — Resumo fixo no rodapé com custo por peça e preço sugerido, atualizado a cada alteração. Com o teclado aberto, fica compacto e não cobre o campo.
- **RF-M008-08** — Expandido, mostra mínimo, sugerido, taxas, lucro por peça e do lote, margem, composição com barras, custo por grama e por hora, e o modo de preço com o percentual, editável ali.
- **RF-M008-09** — Com dado faltando ou inválido, o resumo mostra quantos itens faltam e, expandido, a lista. Tocar em um item leva ao campo ou ao cadastro.
- **RF-M008-10** — Testar um preço e ver taxas, lucro e margem, sem alterar o sugerido.
- **RF-M008-11** — Comparar canais em tela própria e tocar em um para escolhê-lo.

### Salvar

- **RF-M008-12** — Salvar como **Em análise** ou **Aprovada**. Sem nome, pedir o nome ao salvar, sem perder o lugar.
- **RF-M008-13** — Depois de salvar, abrir o detalhe, com Nova simulação e, conforme o caso, Aprovar.
- **RF-M008-14** — Guardar rascunho conforme a RN-M003-06. Ao abrir Nova simulação com rascunho, oferecer Continuar ou Começar do zero.

## Regras

- **RN-M008-01** — O que é gravado é exatamente o que estava na tela ao tocar em salvar (RN-008-06).
- **RN-M008-02** — A soma da composição exibida não é ajustada para dar 100% (RN-007-36).
- **RN-M008-03** — O leitor de tela anuncia custo e preço após uma pausa na digitação, não a cada tecla.

## Critérios de aceite

- **CA-M008-01** — Preencher o exemplo da 007 mostra R$ 10,20, R$ 17,76, R$ 28,40, R$ 9,68, R$ 8,52 e 29,99%.
- **CA-M008-02** — A mesma simulação feita no web e no aplicativo grava todas as colunas iguais, exceto identificador, versão, datas e autoria.
- **CA-M008-03** — Com impressora, material e canal já cadastrados, chegar ao preço exige informar só peso e tempo.
- **CA-M008-04** — Sem tarifa, aparece a pendência, nunca zero.
- **CA-M008-05** — Mudar a tarifa pelo atalho e voltar atualiza o resultado sem perder o digitado.
- **CA-M008-06** — Trocar o canal com comissão ajustada avisa, e desfazer restaura.
- **CA-M008-07** — A simulação salva abre no web com a composição, os ajustes marcados e o autor.
- **CA-M008-08** — O fluxo completo funciona em 360 px com a fonte em 200%.
- **CA-M008-09** — O sistema encerra o aplicativo com a simulação aberta, e o rascunho é oferecido na volta (CA-M003-05).
- **CA-M008-10** — Completar a A1 Mini a partir da simulação devolve o resultado sem perder o digitado.
- **CA-M008-11** — 750 g de um rolo de 750 g com total de R$ 100,00 custam exatamente R$ 100,00 (CA-M005-02).

## Pontos a confirmar

Nenhum.
