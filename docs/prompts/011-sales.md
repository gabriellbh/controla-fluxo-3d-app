# M011 — Vendas

**Depende de:** M006, M007, M010. **Web:** 011. **Decisões:** DM7, DM8.

## Objetivo

Registrar uma venda em menos de um minuto, com o cliente à frente, e saber o lucro antes de fechar.

## Regras do web que valem

RN-011-01 a RN-011-28, RF-011-01 a RF-011-18 e o exemplo de referência da 011.

## Requisitos funcionais

### Registrar

- **RF-M011-01** — Abrir na busca de produtos ativos, por nome ou SKU. Tocar adiciona uma unidade; é possível adicionar vários antes de voltar.
- **RF-M011-02** — Cada item tem quantidade com menos e mais, também digitável, e preço editável. Remover pode ser desfeito.
- **RF-M011-03** — O canal inicia com o padrão, com as taxas dele. Canal sem taxas pede os valores na venda.
- **RF-M011-04** — Taxas, desconto, embalagem extra, frete, data e observações ficam recolhidos, com resumo.
- **RF-M011-05** — Desconto em reais ou percentual, com o equivalente ao lado.
- **RF-M011-06** — Rodapé fixo com recebido, lucro e margem a cada alteração. Expandido, mostra a conta completa e como a taxa fixa foi aplicada.
- **RF-M011-07** — Salvar como **Concluída**, que é o padrão, ou **Pendente**. Prejuízo pede confirmação com o valor.
- **RF-M011-08** — Guardar rascunho conforme a RN-M003-06.

### Consultar e alterar

- **RF-M011-09** — Listar número, data, canal, produtos, unidades, recebido, lucro, margem e situação, agrupadas por data. Totais do filtro no topo, com concluídas e pendentes separadas.
- **RF-M011-10** — Filtrar por período, produto, canal e situação. Com filtro de produto, avisar que os valores são da venda inteira.
- **RF-M011-11** — O detalhe mostra a conta do bruto ao lucro, os itens, o rateio de cada um, a autoria e o motivo do cancelamento.
- **RF-M011-12** — Editar, Concluir, Cancelar, Duplicar e Excluir, conforme a situação. Ação indisponível não aparece.
- **RF-M011-13** — Concluir pede a data e, se os valores mudaram, mostra a diferença e a opção de atualizar.

## Regras

- **RN-M011-01** — Valem os valores mostrados ao salvar (D74).
- **RN-M011-02** — Se a gravação ficar sem resposta, o aplicativo não repete sozinho. Informa que a venda pode ter sido registrada e abre a lista para conferir; o rascunho é mantido até a pessoa decidir (RN-M001-04).
- **RN-M011-03** — O número da venda só aparece depois de salva.
- **RN-M011-04** — "Hoje" é o dia em São Paulo, mesmo com o aparelho em outro fuso.

## Critérios de aceite

- **CA-M011-01** — O exemplo de referência dá lucro de R$ 25,89, e os itens, R$ 21,22 e R$ 4,67; com taxa por unidade, R$ 13,89.
- **CA-M011-02** — Vender uma unidade de um produto pelo canal padrão leva até cinco toques além da busca.
- **CA-M011-03** — Uma venda feita no aplicativo e outra igual no web têm as mesmas colunas de valores e rateio.
- **CA-M011-04** — Desconto maior que o bruto é recusado; de 100%, aceito, com margem "Não aplicável".
- **CA-M011-05** — Tocar duas vezes em Salvar registra uma venda.
- **CA-M011-06** — Perder a rede logo após enviar mostra o aviso da RN-M011-02, sem duplicar.
- **CA-M011-07** — Venda cancelada é só leitura; concluída não oferece Excluir.
- **CA-M011-08** — Totais do filtro iguais aos do web.

## Pontos a confirmar

- Eliminar a dúvida da RN-M011-02 exige uma chave de repetição em `create_sale`, mudança no banco do web. **Proposta:** publicar sem ela e reavaliar se ocorrer na prática.
