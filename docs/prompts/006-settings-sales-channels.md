# M006 — Configurações e canais de venda

**Depende de:** M003. **Web:** 006.

## Objetivo

Consultar e ajustar os parâmetros do negócio e as condições de cada canal.

## Regras do web que valem

Dados e limites da §4 da 006, RN-006-01 a RN-006-14 e RF-006-01 a RF-006-11.

## Requisitos funcionais

### Parâmetros gerais

- **RF-M006-01** — Mostrar no topo o que falta para simular, com atalho para cada campo. Sem pendência, o bloco some.
- **RF-M006-02** — Listar Energia, Manutenção, Mão de obra e Produção com o valor atual. Cada uma abre o próprio formulário.
- **RF-M006-03** — Na manutenção, escolher o modo e ver os campos dos dois, com a indicação de qual vale e o cálculo `orçamento ÷ horas`.
- **RF-M006-04** — Ao mudar o kWh, sugerir a data de hoje conforme a RN-006-09.
- **RF-M006-08** — No detalhe da impressora sem manutenção própria, mostrar o valor geral ("Geral, R$ 0,20/h"), que a M004 deixou só em texto.

### Canais

- **RF-M006-05** — Listar nome, comissão, imposto, taxa fixa com a forma, margem, marca de padrão e "Não configurado".
- **RF-M006-06** — Criar e editar com a soma de comissão, imposto e margem visível durante a digitação, a explicação da taxa fixa e o aviso de conferir as taxas na fonte oficial.
- **RF-M006-07** — No detalhe: Editar, Definir como padrão, Arquivar ou Reativar e Excluir.

## Critérios de aceite

- **CA-M006-01** — Orçamento de R$ 60,00 e 300 h mostram R$ 0,20/h; 0 h é recusado.
- **CA-M006-02** — Comissão de 50%, imposto de 20% e margem de 30% são recusados; margem de 29,99% é aceita.
- **CA-M006-03** — Editar energia no aplicativo e mão de obra no web ao mesmo tempo gera conflito para o segundo (RN-006-11).
- **CA-M006-04** — Canal salvo com taxas zero deixa de ser "Não configurado" nos dois sistemas.
- **CA-M006-05** — Alternar o modo de manutenção não apaga os valores do outro.
- **CA-M006-06** — Resolver a última pendência aberta a partir de uma simulação volta a ela com o resultado calculado.

## Pontos a confirmar

Nenhum.
