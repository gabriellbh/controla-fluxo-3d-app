# M004 — Impressoras

**Depende de:** M003 e dos tipos de material da M005. **Web:** 004.

## Objetivo

Consultar e manter as impressoras pelo celular, com os dados que o cálculo usa.

## Regras do web que valem

Dados e limites da §4 da 004, RN-004-01 a RN-004-09 e RF-004-01 a RF-004-09. A criação dos tipos e da A1 Mini já foi feita no banco.

## Requisitos funcionais

- **RF-M004-01** — Listar em linhas: nome, modelo, potência padrão, depreciação por hora, marca de padrão, situação do cadastro e o que falta. Buscar, filtrar e ordenar como na RF-004-08 e na §7 da 004, com busca e filtros no mesmo formato da lista de rolos.
- **RF-M004-02** — O detalhe mostra **todos** os dados da §4, inclusive fabricante, modelo, potência máxima, standby e observações, a potência por material, o que falta para simular e a autoria. Editar, Definir como padrão, Arquivar ou Reativar e Excluir ficam no menu do detalhe. "Definir como padrão" não aparece na atual nem em arquivada.
- **RF-M004-03** — Criar e editar em uma tela com três grupos: identificação; custo e vida útil; potência e manutenção. A depreciação por hora aparece enquanto se digita.
- **RF-M004-04** — A potência por material lista os tipos existentes, com campo opcional em cada um.
- **RF-M004-05** — Com dado faltando, "Completar cadastro" abre o formulário direto no primeiro campo que falta. A abertura a partir da simulação, com retorno e novo cálculo, é da M008 (RF-M008-06).
- **RF-M004-06** — Mostrar o aviso de estimativas iniciais enquanto valer a RF-004-09.
- **RF-M004-07** — Em "Mais", a linha Impressoras mostra quantos cadastros estão incompletos.

## Diferenças em relação ao design

- As telas não mostram busca, filtros, modelo, standby, manutenção, observações, autoria nem o aviso de estimativa. São acrescentados com os componentes existentes.
- PETG aparece com 95 W no design. É exemplo: o valor inicial do banco é 75 W.
- "Geral, R$ 0,20/h" depende das configurações. Até a M006, manutenção vazia mostra "Usa o valor geral de manutenção."

## Critérios de aceite

- **CA-M004-01** — A impressora salva no aplicativo aparece no web com os mesmos valores, inclusive as potências por material.
- **CA-M004-02** — R$ 2.400,00 e 6.000 h mostram R$ 0,40/h durante a digitação.
- **CA-M004-03** — Impressora em uso não é excluída, e o aplicativo oferece arquivar.
- **CA-M004-04** — Potência máxima menor que a de um material é recusada junto ao campo.
- **CA-M004-05** — "Completar cadastro" na A1 Mini põe o foco no valor de aquisição; preenchidos os dois campos, ela fica Completa. O retorno à simulação é provado na CA-M008-10.

## Pontos a confirmar

Nenhum.
