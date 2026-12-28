# M005 — Materiais e filamentos

**Depende de:** M003. **Web:** 005.

## Objetivo

Registrar uma compra de filamento na hora em que ela chega e obter o custo por grama.

## Regras do web que valem

Dados e limites da §4 da 005, RN-005-01 a RN-005-12 e RF-005-01 a RF-005-11.

## Requisitos funcionais

- **RF-M005-01** — A área tem duas visões: **Rolos** e **Tipos**.
- **RF-M005-02** — Cada rolo mostra tipo, marca, cor, peso, custo total, custo por grama, data de compra (ou de cadastro, se vazia) e situação. Buscar por marca ou cor; filtrar por tipo e situação. A ordenação fica na folha de filtros, e o botão mostra quantos filtros estão ativos.
- **RF-M005-03** — Novo rolo pede tipo, peso, preço e frete na primeira parte da tela, com os três custos calculados visíveis enquanto se digita. Marca, cor, data e observações vêm depois.
- **RF-M005-04** — Criar um tipo sem sair do cadastro do rolo.
- **RF-M005-05** — No detalhe do rolo: Editar, Duplicar, Usar como custo padrão, Arquivar ou Reativar e Excluir.
- **RF-M005-06** — No detalhe do tipo: custo padrão com a data, rolos do tipo, Editar e Excluir. Tocar em um tipo na lista abre o detalhe.
- **RF-M005-07** — "Usar como custo padrão" mostra o valor atual e o novo antes de confirmar.

## Regras

- **RN-M005-01** — O cálculo durante a digitação usa o mesmo módulo decimal do motor.
- **RN-M005-02** — O título do rolo é tipo e cor, como foi digitada; a marca vem na segunda linha. Nas confirmações vale a identificação completa do web: `PLA · Nortefil · Preto`.

## Diferenças em relação ao design

- Não têm desenho e usam os componentes existentes: detalhe do tipo, criação do tipo dentro do rolo, recusa ao excluir tipo em uso, folha de filtros, confirmações de arquivar e excluir.
- No mapa de telas, a lista de tipos abre direto o formulário. Aqui abre o detalhe, por causa da RF-M005-06.
- O título aparece como "PLA preto" no design. Aqui a cor não é passada para minúsculas, para não alterar nomes próprios.

## Critérios de aceite

- **CA-M005-01** — 1.000 g, R$ 100,00 e frete de R$ 10,00 mostram R$ 110,00, R$ 0,1100/g e R$ 110,00/kg.
- **CA-M005-02** — 750 g com total de R$ 100,00 mostram R$ 0,1333/g, e a função de custo devolve exatamente R$ 100,00 para 750 g. Na simulação, é repetido na M008.
- **CA-M005-03** — O custo padrão copiado de um rolo é igual, nas 6 casas, ao que o web gravaria.
- **CA-M005-04** — Se o tipo for excluído por outra pessoa durante o cadastro, a tela explica e mantém o digitado.
- **CA-M005-05** — Rolo em uso não é excluído, e o aplicativo oferece arquivar.
- **CA-M003-03, 04 e 06** — Repetidos com rolos reais: conflito nas duas ordens, falta de rede e cadastro só com o leitor de tela.

## Pontos confirmados em 27/12/2026

- Fotografar a etiqueta fica fora da primeira versão (DM17).
