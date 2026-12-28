# 006 — Configurações e canais de venda

**Status:** `completed` · **Arquivada em:** 24/12/2026 · **Requisitos confirmados em:** 23/12/2026 · **Depende de:** 001 a 005 (arquivadas) · **Entrada:** [`docs/prompts/specs/006-settings-sales-channels.md`](../../../../../prompts/specs/006-settings-sales-channels.md)

## 1. Objetivo

Reunir os parâmetros gerais do negócio e as condições comerciais de cada canal de venda.

## 2. Escopo

**Inclui:** energia, manutenção, mão de obra e reserva para falhas; lista do que falta configurar; cadastro de canais; canal padrão; regra que decide qual manutenção vale.

**Não inclui**

| Item | Onde fica |
| --- | --- |
| Cálculo de custos, preços e taxas | 007 |
| Uso dos parâmetros e canais em simulações | 008 |
| Uso dos canais em vendas | 011 |
| Taxas por categoria ou faixa de preço | Fora desta versão (RN-006-07) |

**Relação com a 004 (arquivada):** a impressora sem manutenção própria já mostra "Usa o valor geral de manutenção.". Esse valor geral nasce aqui. As telas de impressoras não mudam.

## 3. Pessoas e permissões

| Ação | Usuário ativo | Conta desativada ou excluída | Visitante |
| --- | --- | --- | --- |
| Consultar e editar os parâmetros gerais | Sim | Não | Não |
| Criar ou excluir o registro de parâmetros | Não | Não | Não |
| Consultar, criar, editar, arquivar, reativar e excluir canais | Sim | Não | Não |
| Definir o canal padrão | Sim | Não | Não |

Não há papéis (D4). O bloqueio vale no banco (D27).

## 4. Dados

### Parâmetros gerais (registro único)

| Categoria | Campo | Regra |
| --- | --- | --- |
| Energia | Valor do kWh (R$) | De zero a R$ 999.999,999999; até 6 casas. |
| Energia | Data da última atualização | Obrigatória quando há valor; de 01/01/2000 até hoje, em `America/Sao_Paulo`. |
| Energia | Observações | Opcional; até 2.000 caracteres. |
| Manutenção | Modo | "Valor por hora" (inicial) ou "Orçamento mensal". |
| Manutenção | Custo por hora (R$) | De zero a R$ 999.999,9999; até 4 casas. |
| Manutenção | Orçamento mensal (R$) | De zero a R$ 9.999.999.999,99; 2 casas. |
| Manutenção | Horas mensais | Inteiro de 1 a 999.999. |
| Mão de obra | Valor da hora (R$) | De zero a R$ 999.999,99; 2 casas. |
| Produção | Reserva para falhas padrão (%) | Obrigatória; de 0% a 99,99%; inicia em 0%. |

Os demais campos podem ficar vazios, inclusive depois de preenchidos: vazio volta a "Não configurado". Zero digitado é um valor válido.

### Canal de venda

| Campo | Obrigatório | Regra |
| --- | --- | --- |
| Nome | Sim | Até 100 caracteres; único entre os não arquivados, sem diferenciar maiúsculas. |
| Comissão (%), Imposto (%) | Sim | De 0% a 99,99%; 2 casas. |
| Taxa fixa (R$) | Sim | De zero a R$ 999.999,99; 2 casas. |
| Forma da taxa fixa | Se a taxa for maior que zero | "Por unidade vendida" ou "Por pedido"; sem opção pré-marcada. |
| Margem desejada (%) | Sim | De 0% a 99,99%; 2 casas. |
| Embalagem por peça (R$) | Sim | De zero a R$ 999.999,99; 2 casas. |
| Observações | Não | Até 2.000 caracteres. |

Quem não paga uma taxa digita zero. Só os canais iniciais existem com taxas vazias.

Espaços nas pontas são removidos. Texto só com espaços conta como vazio.

## 5. Requisitos funcionais

### Parâmetros gerais

- **RF-006-01** — Mostrar as quatro categorias em seções, cada uma com seu próprio salvamento. Um resumo mostra os valores, e "Editar" abre o formulário da categoria.
- **RF-006-02** — Iniciar tarifa, manutenção e hora de trabalho em branco, indicadas como "Não configurado".
- **RF-006-03** — No modo por orçamento, mostrar `orçamento mensal ÷ horas mensais` enquanto o usuário digita.
- **RF-006-04** — Alternar o modo de manutenção sem perder os valores do outro. Os campos dos dois modos ficam visíveis, e a tela indica qual vale.
- **RF-006-05** — Mostrar o que ainda falta configurar para simular, com atalho para cada campo.

### Canais

- **RF-006-06** — Criar na instalação Venda direta, WhatsApp, Shopee, Mercado Livre e Outros, sem taxas e marcados como "Não configurado".
- **RF-006-07** — Listar, consultar, criar, editar, arquivar e reativar canais. Excluir só os sem uso; para canal em uso, oferecer o arquivamento.
- **RF-006-08** — Mostrar a soma de comissão, imposto e margem enquanto o usuário digita.
- **RF-006-09** — Explicar a taxa fixa na própria tela: "Por unidade: 3 peças pagam 3 taxas" e "Por pedido: 3 peças no mesmo pedido pagam 1 taxa".
- **RF-006-10** — Definir um canal padrão para novas simulações e vendas. Na instalação, é Venda direta.
- **RF-006-11** — Informar que as taxas devem ser conferidas na fonte oficial de cada canal.

## 6. Regras

- **RN-006-01** — Manutenção usada no cálculo: a da impressora, se preenchida; senão, a geral. A origem é mostrada na simulação. *(A regra é feita aqui; a exibição, na 008.)*
- **RN-006-02** — Sem nenhuma manutenção configurada, o resultado fica pendente. Zero digitado é válido.
- **RN-006-03** — `comissão + imposto + margem` deve ser menor que 100%.
- **RN-006-04** — Salvar um canal o marca como configurado, mesmo com taxas zero, pois o usuário as revisou. Um canal configurado não volta a "Não configurado".
- **RN-006-05** — Canal não configurado pode ser escolhido, mas a simulação e a venda exigem informar os valores nela ou configurá-lo antes. *(Aplicada na 008 e na 011.)*
- **RN-006-06** — Mudanças valem só para novos cálculos. Registros existentes mantêm seus retratos. *(Aplicada na 008, 010 e 011.)*
- **RN-006-07** — Taxas variáveis por categoria ou faixa de preço não são automatizadas. O usuário pode criar canais separados, como "Shopee — até R$ X".
- **RN-006-08** — A embalagem do canal é sugerida na simulação e entra no custo unitário. Não é somada de novo na venda. *(Aplicada na 008 e na 011.)*
- **RN-006-09** — Ao mudar o valor do kWh, a data é sugerida como hoje, salvo se o usuário já a tiver editado. Voltar ao valor salvo restaura a data salva. Apagar o valor apaga a data.
- **RN-006-10** — Orçamento e horas mensais são preenchidos juntos ou ficam ambos vazios, em qualquer modo.
- **RN-006-11** — Os parâmetros gerais formam um só registro. Se duas pessoas editarem ao mesmo tempo, mesmo em categorias diferentes, a segunda a salvar recebe o aviso de conflito.
- **RN-006-12** — Só há um canal padrão. Arquivar ou excluir o padrão deixa o sistema sem padrão até alguém escolher outro. Arquivado não pode ser o padrão; não configurado pode.
- **RN-006-13** — Reativar com nome já usado por outro canal não arquivado é recusado, com pedido para renomear. Arquivados podem ser editados, inclusive para isso.
- **RN-006-14** — O modo de preço inicial das simulações é **margem**, com a margem desejada do canal. *(Aplicada na 008; não há campo para isso aqui.)*

### O que falta para simular

| Item | Aparece quando | Grupo |
| --- | --- | --- |
| Valor do kWh | Vazio | Necessário |
| Manutenção geral | O modo escolhido não tem valor | Conforme o uso: "Usada por impressoras sem manutenção própria." |
| Valor da hora | Vazio | Conforme o uso: "Necessário quando houver tempo de trabalho." |
| Canal padrão | Não há padrão, ou ele não está configurado | Conforme o uso: "Sem ele, escolha o canal e informe as taxas em cada simulação." |

## 7. Telas

| Tela | Endereço | Conteúdo |
| --- | --- | --- |
| Parâmetros gerais | `/settings` | Abas, pendências, quatro seções com "Editar" e autoria |
| Energia | `/settings/energy` | Formulário |
| Manutenção | `/settings/maintenance` | Formulário |
| Mão de obra | `/settings/labor` | Formulário |
| Produção | `/settings/production` | Formulário |
| Canais | `/settings/channels` | Abas, busca, situação, tabela e "Novo canal" |
| Novo canal | `/settings/channels/new` | Formulário |
| Detalhe do canal | `/settings/channels/:id` | Dados, autoria e ações |
| Edição do canal | `/settings/channels/:id/edit` | O mesmo formulário |

- **Abas:** "Parâmetros gerais" e "Canais de venda", no resumo e na lista.
- **Atalho das pendências:** abre o formulário com o foco no campo. Sem canal padrão, abre a lista de canais; com padrão não configurado, a edição dele.
- **Lista de canais:** nome, comissão, imposto, taxa fixa com a forma, margem, embalagem e as marcas "Padrão", "Não configurado" e "Arquivado". Filtros `?q=` (nome) e `?status=archived|all`; sem `status`, só os não arquivados. Ordena por nome.
- **Ações do canal:** "Editar", "Definir como padrão", "Arquivar" ou "Reativar" e "Excluir". "Definir como padrão" não aparece no atual nem em arquivado.
- **Depois de salvar:** a categoria volta a `/settings`; o canal abre o detalhe. Depois de excluir: volta à lista.

### Situações

Lista, conflito, registro excluído, falta de rede e saída sem salvar seguem a constituição §6. Além deles:

| Situação | Conteúdo |
| --- | --- |
| Resumo ou detalhe carregando / com erro | Skeleton / mensagem e "Tentar novamente" |
| O canal padrão não pôde ser consultado | O resto do resumo funciona; na pendência: "Não foi possível verificar o canal padrão." e "Tentar novamente" |
| Nada falta | "Tudo configurado para simular." |
| Valor vazio no resumo | "Não configurado" |
| kWh vazio com data preenchida | No valor: "Informe o valor do kWh ou apague a data." |
| kWh preenchido sem data | Na data: "Informe a data da atualização." |
| Data futura / anterior a 2000 / incompleta | "A data não pode ser futura." / "Informe uma data a partir de 01/01/2000." / "Informe uma data válida." |
| Modo por orçamento sem os dois valores | `—` e "Informe o orçamento e as horas mensais." |
| Só orçamento ou só horas | No campo vazio: "Preencha o orçamento e as horas, ou deixe os dois vazios." |
| Horas mensais zero | "Informe um valor maior que zero." |
| Salvar manutenção sem valor no modo escolhido | Permitido; continua "Não configurado" |
| Nenhum canal não arquivado | "Nenhum canal ativo" e "Novo canal" |
| Identificador inválido ou inexistente | "Registro não encontrado" e "Voltar à lista" |
| Taxa, margem ou embalagem vazia | "Preencha este campo." |
| Canal não configurado aberto para edição | "Este canal ainda não foi configurado. Digite 0 no que não se aplica." |
| Taxa fixa maior que zero sem forma | "Escolha como a taxa fixa é cobrada." |
| Soma | "Comissão + imposto + margem: 99,99%"; só valores já digitados; `—` se algum for inválido |
| Soma de 100% ou mais | Na margem: "A soma de comissão, imposto e margem deve ser menor que 100%." |
| Taxas oficiais | "Confira as taxas na fonte oficial do canal. Elas podem mudar." |
| Nome repetido | No campo: "Já existe um registro com estes dados." |
| Reativar com nome repetido | "Já existe um canal ativo com este nome. Renomeie um deles antes de reativar." |
| Confirmar arquivamento | Nome e "Ele deixa de aparecer em novas simulações e vendas."; no padrão, também "O sistema fica sem canal padrão." |
| Confirmar exclusão | Nome e "O canal não pode ser recuperado."; no padrão, também o aviso acima |
| Excluir em uso | "Este canal está em uso e não pode ser excluído." e "Arquivar", se ainda não arquivado |

### Formatos

| Tipo | Exibição |
| --- | --- |
| Valor do kWh | `R$ 0,95/kWh`, de duas a seis casas (novo) |
| Manutenção por hora | `R$ 0,20/h` (já existe) |
| Percentual | `14,00%` (já existe) |

## 8. Requisitos não funcionais

- **RNF-006-01** — WCAG AA, uso completo por teclado e uso em tela de 360 px, sem rolagem lateral.
- **RNF-006-02** — Nenhum valor monetário ou percentual passa por ponto flutuante (D34).

## 9. Critérios de aceite

- **CA-006-01** — Em instalação nova, não há tarifa ou taxa preenchida como se fosse real.
- **CA-006-02** — Orçamento de R$ 60,00 e 300 h mensais resultam em R$ 0,20/h.
- **CA-006-03** — Horas mensais zero são recusadas.
- **CA-006-04** — Comissão 50%, imposto 20% e margem 30% são recusados; com margem de 29,99%, aceitos.
- **CA-006-05** — Mudar o kWh não altera simulações salvas.
- **CA-006-06** — Impressora com manutenção de R$ 0,30/h prevalece sobre a geral de R$ 0,20/h.
- **CA-006-07** — Os valores continuam após atualizar a página e aparecem para outro usuário.
- **CA-006-08** — Alternar o modo de manutenção e salvar mantém os valores do outro modo.
- **CA-006-09** — Mudar o kWh sugere a data de hoje; uma data editada pelo usuário não é trocada; apagar o valor apaga a data.
- **CA-006-10** — Canal com taxa vazia é recusado; com zeros, é salvo e deixa de ser "Não configurado".
- **CA-006-11** — Trocar o canal padrão deixa exatamente um; arquivar ou excluir o padrão deixa nenhum.
- **CA-006-12** — `shopee` é recusado se já houver `Shopee` não arquivado, e aceito se ele estiver arquivado.
- **CA-006-13** — Atualizar o sistema de novo não recria canal excluído nem desfaz edições.
- **CA-006-14** — Dois usuários que editam os parâmetros ao mesmo tempo não sobrescrevem um ao outro: o segundo é avisado.
- **CA-006-15** — Taxa fixa de R$ 4,00 sem forma é recusada; taxa zero sem forma é aceita.

**Provados em parte até existir simulação**

| Critério | Provado aqui | Falta |
| --- | --- | --- |
| CA-006-05 | Nada | Tudo, na 008 |
| CA-006-06 | Função que escolhe a manutenção | Tela de simulação, na 008 |
| RF-006-07 (canal em uso) | Recusa com uma tabela de teste que referencia o canal | Vínculo real, na 008 e na 011 |

## 10. Decisões confirmadas em 23/12/2026

1. O modo de preço inicial das simulações é margem.
2. `/settings` mostra um resumo, com um formulário por categoria.
3. Taxas, margem e embalagem do canal são obrigatórias ao salvar; quem não paga digita zero.
4. Venda direta já vem como canal padrão, mesmo não configurada.

## 11. Premissas aprovadas em 23/12/2026

1. Parâmetros em registro único, com conflito entre categorias.
2. Data do kWh obrigatória quando há valor, entre 01/01/2000 e hoje.
3. Campos dos dois modos de manutenção visíveis; orçamento e horas juntos; horas inteiras.
4. kWh sempre necessário; os outros itens, conforme o uso.
5. Forma da taxa fixa obrigatória só com taxa maior que zero.
6. Canal padrão com as mesmas regras da impressora padrão.
7. Nome do canal até 100 caracteres, sem diferenciar maiúsculas.
8. kWh com 6 casas, manutenção por hora com 4 e o restante com 2.

**Detalhes incluídos ao escrever a spec, a conferir na aprovação:** limites máximos da §4, busca por nome na lista de canais, textos da §7 e exigência do par orçamento e horas também no modo direto.

Não há pendência de requisito.
