# 004 — Impressoras

**Status:** `completed` · **Arquivada em:** 23/12/2026 · **Aprovada em:** 23/12/2026 · **Depende de:** 001 a 003 (arquivadas) · **Entrada:** [`docs/prompts/specs/004-printers.md`](../../../../../prompts/specs/004-printers.md)

## 1. Objetivo

Cadastrar as impressoras e os dados usados no cálculo de energia, depreciação e manutenção.

## 2. Escopo

**Inclui:** lista, consulta, criação, edição, arquivamento, exclusão, impressora padrão, A1 Mini inicial, tipos de material iniciais (só o nome) e a regra que sugere a potência.

**Não inclui**

| Item | Onde fica |
| --- | --- |
| Custo padrão e telas de tipos de material; rolos | 005 |
| Manutenção geral por hora | 006 |
| Custo de energia, depreciação e manutenção de uma impressão | 007 |
| Uso da impressora em simulações e produtos | 008 e 010 |

**Relação com as outras specs**

- **003:** a área "Impressoras" deixa de mostrar "Em construção". CA-003-02 a CA-003-06, provados lá com telas de teste, são repetidos aqui com impressoras reais.
- **005:** o RF-005-01 (tipos PLA, PETG, ABS e TPU) é antecipado para esta spec. A 005 acrescenta o custo e as telas à mesma tabela.

## 3. Pessoas e permissões

| Ação | Usuário ativo | Conta desativada ou excluída | Visitante |
| --- | --- | --- | --- |
| Consultar, criar, editar, arquivar, reativar e excluir impressoras | Sim | Não | Não |
| Definir a impressora padrão | Sim | Não | Não |
| Consultar tipos de material | Sim | Não | Não |
| Alterar tipos de material | Não, até a 005 | Não | Não |

Não há papéis (D4). O bloqueio vale no banco (D27).

## 4. Dados

| Campo | Obrigatório | Regra |
| --- | --- | --- |
| Nome | Sim | Até 100 caracteres; único entre as não arquivadas, sem diferenciar maiúsculas. |
| Fabricante, modelo | Não | Até 100 caracteres cada. |
| Valor de aquisição (R$) | Para simular | Maior ou igual a zero; 2 casas. |
| Vida útil (h) | Para simular | Inteiro maior que zero. |
| Potência média padrão (W) | Para simular | Maior que zero; até 2 casas. |
| Potência média por tipo de material (W) | Não | Uma por tipo; maior que zero; até 2 casas. |
| Potência máxima (W) | Não | Maior ou igual a todas as potências médias; até 2 casas. |
| Potência em standby (W) | Não | Maior ou igual a zero; até 2 casas. |
| Manutenção por hora (R$) | Não | Maior ou igual a zero; até 4 casas. Vazio usa o valor geral (006). |
| Observações | Não | Até 2.000 caracteres. |

Espaços nas pontas são removidos. Texto só com espaços conta como vazio.

**Limites técnicos:** valor de aquisição até R$ 9.999.999.999,99; vida útil até 999.999 h; potências até 999.999,99 W; manutenção até R$ 999.999,9999. Acima disso: "Informe um valor até …".

### Impressora inicial

| Campo | Bambu Lab A1 Mini |
| --- | --- |
| Nome | Bambu Lab A1 Mini |
| Fabricante / modelo | Bambu Lab / A1 Mini |
| Potência média PLA / PETG | 80 W / 75 W |
| Potência média padrão | 80 W |
| Potência máxima / standby | 150 W / 7 W |
| Valor, vida útil e manutenção | Em branco |
| Padrão | Sim |

## 5. Requisitos funcionais

- **RF-004-01** — Listar impressoras com nome, modelo, potência padrão, depreciação por hora e situação do cadastro.
- **RF-004-02** — Criar, consultar e editar impressoras.
- **RF-004-03** — Mostrar a depreciação por hora enquanto o usuário digita.
- **RF-004-04** — Permitir salvar sem os dados "para simular", marcando o cadastro como **Incompleto** e listando o que falta.
- **RF-004-05** — Arquivar e reativar. Arquivadas podem ser consultadas e não aparecem em novas simulações.
- **RF-004-06** — Excluir só quando nenhuma simulação ou produto a referencia. Caso contrário, oferecer o arquivamento.
- **RF-004-07** — Definir uma impressora como padrão, pré-selecionada em novas simulações.
- **RF-004-08** — Buscar por nome, fabricante e modelo; filtrar por cadastro (completo ou incompleto) e situação. A lista abre só com as não arquivadas. *(Incluído no planejamento.)*
- **RF-004-09** — Identificar os consumos da impressora inicial como **estimativas iniciais editáveis**, até que alguma potência dela seja alterada.
- **RF-004-10** — Criar na instalação os tipos PLA, PETG, ABS e TPU, para receber a potência por tipo. *(Antecipado da 005.)*

## 6. Regras

- **RN-004-01** — Vazio significa "não informado", não zero. Impressora incompleta não gera resultado de simulação.
- **RN-004-02** — A potência sugerida é a do tipo de material; sem ela, a padrão.
- **RN-004-03** — Com vários materiais, usa-se o tipo de maior peso total; em empate, a maior potência entre os empatados.
- **RN-004-04** — Potência máxima e standby são informativas e não entram no custo.
- **RN-004-05** — Alterar a impressora não altera simulações, produtos ou vendas existentes.
- **RN-004-06** — Só há uma impressora padrão. Arquivá-la remove essa marcação.
- **RN-004-07** — Reativar com nome já usado por outra não arquivada é recusado, com pedido para renomear. Arquivadas podem ser editadas, inclusive para isso.
- **RN-004-08** — Arquivar ou excluir a padrão deixa o sistema sem padrão até alguém escolher outra. Arquivada não pode ser a padrão; incompleta pode.
- **RN-004-09** — `depreciação por hora = valor de aquisição ÷ vida útil`, sem valor residual. Falta um dos dois: não informada.

**O que torna o cadastro completo:** valor de aquisição, vida útil e potência média padrão. Zero no valor de aquisição conta como informado. A manutenção vazia não o torna incompleto.

## 7. Telas

| Tela | Endereço | Conteúdo |
| --- | --- | --- |
| Lista | `/printers` | Busca, filtros, tabela e "Nova impressora" |
| Criação | `/printers/new` | Formulário |
| Detalhe | `/printers/:id` | Dados, pendências, depreciação, autoria e ações |
| Edição | `/printers/:id/edit` | O mesmo formulário |

- **Filtros no endereço:** `?q=`, `?registration=complete|incomplete` e `?status=archived|all`. Sem `status`, só as não arquivadas.
- **Ordenação:** nome (padrão) e potência padrão.
- **Lista:** marcas "Padrão", "Arquivada" e "Incompleto", esta última com o que falta.
- **Detalhe:** "Editar" no cabeçalho; "Definir como padrão", "Arquivar" ou "Reativar" e "Excluir" no conteúdo. "Definir como padrão" não aparece na atual nem em arquivada.
- **Depois de salvar:** abre o detalhe. Depois de excluir: volta à lista.

### Situações

Lista, conflito, registro excluído, falta de rede e saída sem salvar seguem os padrões da constituição §6. Além deles:

| Situação | Conteúdo |
| --- | --- |
| Nenhuma impressora não arquivada | "Nenhuma impressora ativa" e "Nova impressora" |
| Detalhe carregando / com erro | Skeleton / mensagem e "Tentar novamente" |
| Endereço com identificador inválido ou inexistente | "Registro não encontrado" e "Voltar à lista" |
| Tipos de material não carregam no formulário | Mensagem e "Tentar novamente"; o formulário não abre sem eles |
| Consumos iniciais | "Estimativas iniciais. Ajuste-as conforme o consumo da sua impressora." |
| Depreciação sem os dois valores | `—` e "Informe o valor de aquisição e a vida útil." |
| Manutenção vazia | "Usa o valor geral de manutenção." |
| Vida útil ou potência média zero | "Informe um valor maior que zero." |
| Vida útil com casas decimais | "Use um número inteiro." |
| Potência máxima menor que uma média | No campo da máxima: "A potência máxima deve ser maior ou igual às potências médias." |
| Nome repetido | No campo: "Já existe um registro com estes dados." |
| Reativar com nome repetido | "Já existe uma impressora ativa com este nome. Renomeie uma delas antes de reativar." |
| Confirmar arquivamento | Nome e "Ela deixa de aparecer em novas simulações."; na padrão, também "O sistema fica sem impressora padrão." |
| Confirmar exclusão | Nome e "A impressora não pode ser recuperada."; na padrão, também o aviso acima |
| Excluir em uso | "Esta impressora está em uso e não pode ser excluída." e "Arquivar", se ainda não arquivada |

### Formatos novos

| Tipo | Exibição | Regra |
| --- | --- | --- |
| Potência | `80 W` | Até duas casas, só quando necessário. |
| Custo por hora | `R$ 0,40/h` | De duas a quatro casas: `R$ 0,3333/h`. |
| Vida útil | `6.000 h` | Inteiro. |

## 8. Requisitos não funcionais

- **RNF-004-01** — WCAG AA, uso completo por teclado e uso em tela de 360 px, sem rolagem lateral.
- **RNF-004-02** — Nenhum valor monetário ou potência passa por ponto flutuante (D34).
- **RNF-004-03** — A impressora e as potências por tipo são gravadas juntas ou nada é gravado (RN-003-03 da 003).

## 9. Critérios de aceite

- **CA-004-01** — Em instalação nova, a A1 Mini aparece com os consumos da §4, como Incompleta e como padrão.
- **CA-004-02** — Valor de R$ 2.400,00 e vida útil de 6.000 h mostram R$ 0,40/h.
- **CA-004-03** — Vida útil zero é recusada.
- **CA-004-04** — É possível cadastrar e usar uma segunda impressora.
- **CA-004-05** — Com PLA a 80 W e PETG a 75 W, a simulação de PETG sugere 75 W.
- **CA-004-06** — Impressora usada em simulação não pode ser excluída, mas pode ser arquivada.
- **CA-004-07** — Mudar o valor de aquisição não altera uma simulação salva.
- **CA-004-08** — `a1 mini` é recusado se já houver `A1 Mini` não arquivada, e aceito se ela estiver arquivada.
- **CA-004-09** — Trocar a padrão deixa exatamente uma; arquivar a padrão deixa nenhuma.
- **CA-004-10** — Atualizar o sistema de novo não recria a A1 Mini excluída nem desfaz edições.
- **CA-003-02 a CA-003-06** — Repetidos com impressoras reais: máscara monetária, filtro após atualizar, conflito entre dois usuários, falta de conexão e cadastro só por teclado.

**Provados em parte até existir simulação**

| Critério | Provado aqui | Falta, na 008 |
| --- | --- | --- |
| CA-004-04 | Cadastro e escolha como padrão | Uso em simulação |
| CA-004-05 | Função que sugere a potência | Tela de simulação |
| CA-004-06 | Recusa com uma tabela de teste que referencia a impressora | Vínculo real; a 010 repete com produtos |
| CA-004-07 | Nada | Tudo |

## 10. Decisões confirmadas em 23/12/2026

1. Os tipos de material nascem aqui, só com nome.
2. A A1 Mini já vem como padrão, mesmo incompleta.
3. A depreciação não desconta valor residual.
4. Nome sem diferenciar maiúsculas; sem padrão automática; casas decimais; busca e filtros.

## 11. Premissas aprovadas em 23/12/2026

1. O aviso de estimativa some quando qualquer potência da impressora inicial muda; salvar outros campos não o remove.
2. O custo por hora mostra de duas a quatro casas.
3. Os limites técnicos da §4.
4. Arquivadas podem ser editadas.
5. Não há ação para "desmarcar" a padrão; troca-se por outra ou arquiva-se.
6. A lista não ordena por depreciação.

Não há pendência de requisito.
