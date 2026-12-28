# 005 — Materiais e filamentos

**Status:** `completed` · **Arquivada em:** 23/12/2026 · **Requisitos confirmados em:** 23/12/2026 · **Depende de:** 001 a 004 (arquivadas) · **Entrada:** [`docs/prompts/specs/005-materials.md`](../../../../../prompts/specs/005-materials.md)

## 1. Objetivo

Registrar as compras de filamento e obter o custo por grama usado nas simulações.

- **Tipo de material:** PLA, PETG, ABS, TPU etc. Pode ter um custo padrão por kg.
- **Rolo:** uma compra específica. O mesmo tipo pode ter vários rolos, com preços diferentes.

## 2. Escopo

**Inclui:** cadastro de rolos; cadastro de tipos de material; custo padrão digitado ou copiado de um rolo; cálculo do custo total, por grama e por quilograma.

**Não inclui**

| Item | Onde fica |
| --- | --- |
| Escolher rolo ou custo padrão em uma simulação | 008 |
| Custo do material de uma impressão | 007 |
| Saldo do rolo | Fora desta versão |

**Relação com a 004 (arquivada)**

- Os tipos PLA, PETG, ABS e TPU já existem, só com nome (D38). Esta spec acrescenta o custo e as telas.
- Substitui a linha "Alterar tipos de material: Não, até a 005" da 004 §3.
- Como tipos passam a poder ser excluídos, o formulário de impressora ganha uma mensagem própria para esse caso (RF-005-11).

## 3. Pessoas e permissões

| Ação | Usuário ativo | Conta desativada ou excluída | Visitante |
| --- | --- | --- | --- |
| Consultar, criar, editar e excluir tipos de material | Sim | Não | Não |
| Definir o custo padrão | Sim | Não | Não |
| Consultar, criar, editar, duplicar, arquivar, reativar e excluir rolos | Sim | Não | Não |

Não há papéis (D4). O bloqueio vale no banco (D27).

## 4. Dados

### Tipo de material

| Campo | Obrigatório | Regra |
| --- | --- | --- |
| Nome | Sim | Até 100 caracteres; único, sem diferenciar maiúsculas. |
| Custo padrão por kg (R$) | Não | De zero a R$ 999.999.999.999; até 6 casas. |
| Custo padrão alterado em | Automático | Ver RN-005-09. |

### Rolo

| Campo | Obrigatório | Regra |
| --- | --- | --- |
| Tipo de material | Sim | Escolher ou criar na hora. |
| Marca, cor | Não | Até 100 caracteres cada. |
| Peso líquido (g) | Sim | Maior que zero; até 999.999,99; 2 casas. Peso do filamento, sem o carretel. |
| Preço de aquisição (R$) | Sim | De zero a R$ 999.999,99; 2 casas. |
| Frete (R$) | Não | De zero a R$ 999.999,99; 2 casas. Vazio é gravado como zero. |
| Data de compra | Não | De 01/01/2000 até hoje, no fuso `America/Sao_Paulo`. |
| Observações | Não | Até 2.000 caracteres. |

Espaços nas pontas são removidos. Texto só com espaços conta como vazio.

## 5. Requisitos funcionais

- **RF-005-01** — Os tipos PLA, PETG, ABS e TPU começam sem custo padrão e sem rolos. *(Os nomes foram criados na 004.)*
- **RF-005-02** — Listar, criar, consultar, editar e excluir tipos de material.
- **RF-005-03** — Listar rolos com tipo, marca, cor, peso, custo total, custo por grama, data de compra, data de cadastro e situação.
- **RF-005-04** — Pesquisar rolos por marca ou cor e filtrar por tipo e situação.
- **RF-005-05** — Criar, consultar, editar e duplicar rolos. Duplicar abre um novo cadastro preenchido, com a data de compra em branco.
- **RF-005-06** — Calcular ao digitar: custo total, custo por grama e custo por quilograma.
- **RF-005-07** — Definir o custo padrão digitando um valor por kg ou copiando o de um rolo.
- **RF-005-08** — Arquivar e reativar rolos. Arquivados não aparecem para novas escolhas.
- **RF-005-09** — Excluir só registros sem uso. Para rolo em uso, oferecer o arquivamento.
- **RF-005-10** — Criar um tipo dentro do cadastro do rolo, informando só o nome. *(Detalha "criar na hora" da entrada.)*
- **RF-005-11** — Se o tipo escolhido for excluído por outra pessoa durante o preenchimento, explicar o que houve, sem perder o que foi digitado, em rolos e em impressoras. *(Incluído no planejamento.)*

## 6. Regras

- **RN-005-01** — `custo total = preço + frete`.
- **RN-005-02** — `custo por grama = custo total ÷ peso líquido`; `custo por kg = custo total × 1.000 ÷ peso líquido`. O arredondamento é só visual.
- **RN-005-03** — O custo por kg usado no motor (`precoKg`) inclui o frete.
- **RN-005-04** — Copiar o custo de um rolo grava o valor daquele momento, com 6 casas. Mudanças posteriores no rolo não alteram o custo padrão.
- **RN-005-05** — Na simulação, o usuário escolhe um rolo ou o custo padrão. Sem custo padrão, a opção fica indisponível, com explicação. *(Aplicada na 008.)*
- **RN-005-06** — A simulação grava tipo, identificação do rolo, origem do custo e custo por grama. Alterações posteriores não a modificam. *(Aplicada na 008.)*
- **RN-005-07** — O sistema não controla o saldo do rolo.
- **RN-005-08** — O custo padrão é um valor escolhido pelo usuário, nunca a média dos rolos. Vazio é "não informado"; zero digitado é válido.
- **RN-005-09** — A data do custo padrão muda só quando o valor muda. Apagar o custo apaga a data.
- **RN-005-10** — Tipo com rolos, inclusive arquivados, ou com potência em alguma impressora não pode ser excluído. Tipos não têm arquivamento.
- **RN-005-11** — Rolos iguais podem coexistir. Rolo arquivado pode ser editado, duplicado e usado como origem do custo padrão. A cópia nasce ativa.
- **RN-005-12** — O tipo criado pelo cadastro do rolo é salvo na hora e permanece mesmo que o rolo seja cancelado.

**Identificação do rolo nas telas:** tipo, marca e cor, como `PLA · Voolt · Preto`. Partes vazias são omitidas.

## 7. Telas

| Tela | Endereço | Conteúdo |
| --- | --- | --- |
| Rolos | `/materials` | Abas, busca, filtros, tabela e "Novo rolo" |
| Novo rolo | `/materials/new` | Formulário; `?from=<id>` preenche a partir de outro rolo |
| Detalhe do rolo | `/materials/:id` | Dados, custos, autoria e ações |
| Edição do rolo | `/materials/:id/edit` | O mesmo formulário |
| Tipos de material | `/materials/types` | Abas, busca, tabela e "Novo tipo" |
| Novo tipo | `/materials/types/new` | Nome e custo padrão |
| Detalhe do tipo | `/materials/types/:id` | Dados, data do custo, autoria e ações |
| Edição do tipo | `/materials/types/:id/edit` | O mesmo formulário |

- **Abas:** "Rolos" e "Tipos de material", nas duas listas.
- **Lista de rolos:** filtros `?q=`, `?type=<id>` e `?status=archived|all`. Sem `status`, só os não arquivados. Ordena por cadastro (padrão, do mais recente ao mais antigo), custo por grama e data de compra; rolos sem data ficam sempre no fim.
- **Lista de tipos:** nome, custo padrão e data do custo. Busca por nome; ordena por nome.
- **Ações do rolo:** "Editar", "Duplicar", "Usar como custo padrão", "Arquivar" ou "Reativar" e "Excluir".
- **Ações do tipo:** "Editar", "Ver rolos" (lista filtrada pelo tipo, com arquivados) e "Excluir".
- **Depois de salvar:** abre o detalhe. Depois de excluir: volta à lista correspondente.

### Situações

Lista, conflito, registro excluído, falta de rede e saída sem salvar seguem a constituição §6. Além deles:

| Situação | Conteúdo |
| --- | --- |
| Nenhum rolo não arquivado | "Nenhum rolo ativo" e "Novo rolo" |
| Nenhum tipo | "Nenhum tipo de material" e "Novo tipo" |
| Detalhe carregando / com erro | Skeleton / mensagem e "Tentar novamente" |
| Identificador inválido ou inexistente, inclusive em `?from=` | "Registro não encontrado" e "Voltar à lista" |
| Tipos não carregam no formulário do rolo | Mensagem e "Tentar novamente"; o formulário não abre sem eles |
| Tipos não carregam no filtro da lista | O filtro fica desativado; a lista continua utilizável |
| Custo sem peso ou preço válidos | `—` e "Informe o peso e o preço." |
| Tipo não escolhido | "Escolha o tipo de material." |
| Peso zero | "Informe um valor maior que zero." |
| Data futura | "A data de compra não pode ser futura." |
| Data anterior a 2000 | "Informe uma data a partir de 01/01/2000." |
| Data incompleta | "Informe uma data válida." |
| Nome de tipo repetido | No campo: "Já existe um registro com estes dados." |
| Tipo excluído durante o cadastro do rolo | No campo Tipo: "Este tipo foi excluído. Escolha outro." A lista de opções é atualizada. |
| Tipo excluído durante o cadastro da impressora | No topo: "O tipo Nylon foi excluído. Apague a potência dele para salvar." |
| Tipo sem custo padrão | `—` |
| Confirmar custo padrão | "Usar R$ 110,00/kg como custo padrão de PLA?" e "O valor atual é R$ 95,00/kg." ou "Este tipo ainda não tem custo padrão." |
| Custo do rolo já é o padrão | No lugar do botão: "Este já é o custo padrão de PLA." |
| Confirmar arquivamento do rolo | Identificação e "Ele deixa de aparecer em novas simulações." |
| Confirmar exclusão | Identificação e "O rolo não pode ser recuperado." ou "O tipo não pode ser recuperado." |
| Excluir rolo em uso | "Este rolo está em uso e não pode ser excluído." e "Arquivar", se ainda não arquivado |
| Excluir tipo em uso | "Este tipo está em uso por rolos ou impressoras, inclusive arquivados, e não pode ser excluído." |

### Formatos

| Tipo | Exibição |
| --- | --- |
| Custo por grama | `R$ 0,1100/g` (já existe) |
| Custo por kg | `R$ 110,00/kg` (novo) |
| Peso | `1.000 g` (já existe) |

O custo padrão é exibido com duas casas; o campo de edição mostra todas as que ele tiver.

## 8. Requisitos não funcionais

- **RNF-005-01** — WCAG AA, uso completo por teclado e uso em tela de 360 px, sem rolagem lateral.
- **RNF-005-02** — Nenhum valor monetário ou peso passa por ponto flutuante (D34).

## 9. Critérios de aceite

- **CA-005-01** — Rolo de 1.000 g, preço R$ 100,00 e frete R$ 10,00 mostra total de R$ 110,00, R$ 0,1100/g e R$ 110,00/kg.
- **CA-005-02** — Dois rolos de PLA com preços diferentes coexistem e podem ser escolhidos separadamente.
- **CA-005-03** — Peso zero é recusado; preço e frete zero são aceitos.
- **CA-005-04** — Alterar o preço do rolo mantém o custo por grama de simulação já salva.
- **CA-005-05** — Rolo em uso não pode ser excluído, mas pode ser arquivado.
- **CA-005-06** — Rolo de 750 g com custo total de R$ 100,00 mostra R$ 0,1333/g, mas 750 g custam exatamente R$ 100,00.
- **CA-005-07** — Copiar o custo do rolo do CA-005-06 grava 133,333333 por kg; mudar depois o preço do rolo não altera o custo padrão.
- **CA-005-08** — PLA, com potência na A1 Mini, não pode ser excluído; um tipo sem rolos nem potências pode.
- **CA-005-09** — `pla` é recusado se já houver `PLA`.
- **CA-005-10** — Data de compra de hoje é aceita; a de amanhã é recusada, na tela e no banco.
- **CA-005-11** — Duplicar abre o formulário preenchido, sem data de compra; salvar cria outro rolo e não altera o original.
- **CA-005-12** — Renomear um tipo mantém a data do custo padrão; mudar o custo a atualiza; apagá-lo a remove.
- **CA-005-13** — Salvar um rolo ou uma impressora com um tipo recém-excluído mostra a mensagem da §7 e mantém o que foi digitado.

**Provados em parte até existir simulação**

| Critério | Provado aqui | Falta, na 008 |
| --- | --- | --- |
| CA-005-02 | Dois rolos coexistem na lista e no detalhe | Escolha na simulação |
| CA-005-04 | Nada | Tudo |
| CA-005-05 | Recusa com uma tabela de teste que referencia o rolo | Vínculo real |

## 10. Decisões confirmadas em 23/12/2026

1. O custo padrão é um valor escolhido, não a média dos rolos.
2. "Materiais" abre na lista de rolos, com a aba "Tipos de material".
3. O custo é copiado pelo botão "Usar como custo padrão", no detalhe do rolo, com confirmação do valor atual e do novo.
4. O tipo criado durante o cadastro do rolo pede só o nome e é salvo na hora.

## 11. Premissas aprovadas em 23/12/2026

1. Limites e casas decimais de peso, preço, frete e custo padrão.
2. Frete vazio gravado como zero.
3. Data de compra entre 01/01/2000 e hoje.
4. Data do custo padrão ligada só à mudança do valor.
5. Lista de rolos aberta com os não arquivados, do cadastro mais recente ao mais antigo.
6. Rolos repetidos são válidos; arquivados podem ser editados, duplicados e copiados.
7. Tipos sem arquivamento.
8. Correção da mensagem também em Impressoras.

Não há pendência de requisito.
