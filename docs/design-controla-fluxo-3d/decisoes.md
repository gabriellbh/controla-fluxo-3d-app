# Decisões sem estar no pedido

**As 13 decisões abaixo foram aprovadas em 27/12/2026.** O que mudar aqui muda também a M003.

## Aprovadas

| # | Decisão | Por quê |
| --- | --- | --- |
| 1 | Cor nova, `warning` `#8A4B00`, para pendente e incompleto. | A paleta não tinha cor de pendência. O laranja dos gráficos, `#BB6802`, não alcança o contraste AA em texto pequeno. |
| 2 | "Criar" é um botão na largura da tela, acima da barra, e não um botão flutuante. | O flutuante cobria valores da lista. |
| 3 | O produto e o resultado dizem "Dá para descontar até R$ 10,64 sem prejuízo". | É a pergunta feita diante do cliente. É só `preço − mínimo`. |
| 4 | A régua de preço mostra custo, mínimo e preço na mesma linha. | Mostra o espaço para desconto sem fazer conta. |
| 5 | Na conta da venda, cada barra começa onde a anterior terminou. | Mostra quanto do bruto cada custo consome. |
| 6 | O detalhe da venda abre pelo lucro, e a conta vem depois. | É a resposta procurada. O bruto continua como início da conta. |
| 7 | Ações principais ficam logo abaixo do valor; as raras, no menu. | Ficam visíveis sem ocupar o rodapé. |
| 8 | A comparação de simulações é uma tabela com rolagem para o lado e a coluna de rótulos fixa. Há um botão que leva à última coluna. | A RF-M009-08 deixou a escolha para o design. |
| 9 | A quarta visão dos relatórios se chama "Preços" na navegação e "Sugerido × praticado" no título. | O nome completo não cabia ao lado das outras três. |
| 10 | Com fonte acima de 140%, "Salvar em análise" e "Salvar aprovada" viram "Salvar", com a escolha em folha. | Os dois não cabem em 360 px. |
| 11 | Em fonte 200%, o valor principal cresce só até 150% e a barra inferior até 115%. O resto cresce por inteiro. | `R$ 4.812,60` quebraria a linha, e "Simulações" não caberia na aba. |
| 12 | Sair de uma simulação ou venda oferece guardar o rascunho. Nos outros formulários, pergunta só se quer descartar. | Segue a proposta da M003. |
| 13 | Ao concluir uma pendente com valores alterados, vem marcado manter o custo do registro. | É o comportamento da RN-011-20. |

## Dados inventados

O pedido trazia os exemplos principais. Estes completam as telas, e todas as somas fecham com os totais dados:

- evolução de julho a dezembro, produtos e canais nos relatórios, somando R$ 4.812,60, R$ 1.246,30, 121 vendas e 168 unidades;
- comissão de 12%, imposto de 6% e taxa de R$ 6,00 no Mercado Livre, obtidos dos preços pedidos;
- a venda com prejuízo de R$ 3,20: um Suporte de fone a R$ 22,00, na Shopee, com frete de R$ 6,60;
- as variações do Suporte de fone na comparação e os novos cadastros em Atualizar parâmetros;
- as marcas Nortefil e Camada, a impressora Bancada 2 e o canal Loja própria.

A A1 Mini aparece Incompleta na lista de impressoras e completa na simulação, porque os dois exemplos foram pedidos. São momentos diferentes.

## Requisitos das specs ainda sem desenho

O pedido não os incluía, e as specs os citam:

- detalhe do canal, com Definir como padrão, Arquivar e Excluir (RF-M006-07);
- detalhe do tipo de material, com os rolos dele (RF-M005-06);
- Informar custo do produto, sem simulação (RF-M010-06);
- recorte da foto e permissão de câmera negada (RF-M010-08 e RF-M010-09);
- resumo das configurações no Início quando há pendência (RF-M012-05).

O seletor "Este mês" ou "Todo o período" do Início (M012) também não foi desenhado: continua a confirmar.

## O que foi conferido

- Os 119 quadros em 390 px e as 105 telas do aplicativo também em 360 × 640: nenhum texto fora da tela ou valor cortado.
- Contraste de no mínimo 4,5:1 nos textos, fora das telas com folha ou diálogo aberto, e toque de 48 px nos controles.
- Início, Nova simulação e Detalhe da venda em 360 px com fonte em 200%.
- As contas do protótipo reproduzem os exemplos de referência das specs 007 e 011.
- Vender uma unidade no canal padrão leva 3 toques depois da busca.

**Não conferido:** leitor de tela, foco em aparelho real e o código Dart em execução.
