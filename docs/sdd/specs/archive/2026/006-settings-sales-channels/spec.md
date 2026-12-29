# 006 — Configurações e canais de venda

**Status:** `completed` · **Arquivada em:** 28/12/2026 · **Aprovada em:** 28/12/2026 · **Depende de:** 003 e 004 · **Entrada:** [M006](../../../../../prompts/006-settings-sales-channels.md) · **Web:** [006](../../../../../web/sdd/specs/archive/2026/006-settings-sales-channels/spec.md)

## 1. Objetivo

Consultar e ajustar pelo celular os parâmetros do negócio e as condições de cada canal de venda.

## 2. Escopo

**Inclui:** resumo das configurações com o que falta; energia, manutenção, mão de obra e produção; lista, detalhe, criação, edição, padrão, arquivamento e exclusão de canais; valor geral de manutenção no detalhe da impressora; a área Configurações em "Mais".

**Não inclui**

| Item | Onde fica |
| --- | --- |
| Uso dos parâmetros e canais no cálculo | M008 |
| Volta à simulação com o resultado calculado (CA-M006-06) | M008; aqui, só a volta à tela que abriu o formulário |
| Uso dos canais em vendas | M011 |
| Linha Backup, que o design mostra em Configurações | M014 |

Toda conta ativa pode tudo aqui. A linha de parâmetros e os canais iniciais já existem no banco.

## 3. Dados

Campos e limites da [§4 da 006 do web](../../../../../web/sdd/specs/archive/2026/006-settings-sales-channels/spec.md#4-dados), sem mudança. Em resumo:

| Formulário | Campo | Obrigatório | Regra |
| --- | --- | --- | --- |
| Energia | Tarifa (R$/kWh) | Não | de 0 a 999.999,999999; 6 casas |
| Energia | Data da tarifa | Com tarifa | de 01/01/2000 a hoje, em São Paulo |
| Energia | Observações | Não | até 2.000 caracteres |
| Manutenção | Modo | Sim | "Valor por hora" ou "Orçamento por mês" |
| Manutenção | Valor por hora | Não | de 0 a 999.999,9999; 4 casas |
| Manutenção | Orçamento e horas por mês | Os dois ou nenhum | até 9.999.999.999,99, 2 casas; inteiro de 1 a 999.999 |
| Mão de obra | Valor da hora | Não | de 0 a 999.999,99; 2 casas |
| Produção | Reserva para falhas (%) | Sim | de 0 a 99,99; 2 casas |
| Canal | Nome | Sim | até 100 caracteres; único entre os não arquivados, sem diferenciar maiúsculas |
| Canal | Comissão, imposto, margem (%) | Sim | de 0 a 99,99 cada; 2 casas; soma menor que 100 |
| Canal | Taxa fixa e embalagem por peça (R$) | Sim | de 0 a 999.999,99; 2 casas |
| Canal | Forma da taxa fixa | Com taxa maior que zero | "Por unidade" ou "Por pedido"; nada vem marcado |
| Canal | Observações | Não | até 2.000 caracteres |

Vazio é "Não configurado"; zero digitado é valor.

## 4. Requisitos funcionais

### Parâmetros

- **RF-M006-01** — "Falta configurar" no topo, com um atalho por item (§6). Sem pendência, o bloco some.
- **RF-M006-02** — Energia, Manutenção, Mão de obra e Produção com o valor atual e um apoio. Tocar abre o formulário da categoria.
- **RF-M006-03** — Na manutenção, os campos do modo escolhido vêm primeiro, com "Vale para as simulações" e o resultado de `orçamento ÷ horas`. Os do outro modo ficam abaixo, editáveis, com "não usado agora".
- **RF-M006-04** — Mudar a tarifa sugere a data de hoje, conforme a RN-006-09.
- **RF-M006-08** — No detalhe da impressora sem manutenção própria: "Geral, R$ 0,20/h"; sem valor geral, "Geral, não configurada".
- **RF-M006-09** — "Canais de venda" no resumo, com a quantidade de não arquivados e quantos não estão configurados.
- **RF-M006-10** — "Configurações" em "Mais", com "Custos e canais". A palavra "backup", do design, entra na M014.

### Canais

- **RF-M006-05** — Cada linha mostra nome, comissão + imposto, taxa fixa com a forma, margem, "Padrão", "Não configurado" e "Arquivado". Comissão, imposto e taxa fixa em zero aparecem como "Sem taxas".
  - Busca por nome. Filtro de situação: ativos (inicial), arquivados, todos. Ordem por nome.
- **RF-M006-06** — No formulário, a soma dos três percentuais muda a cada tecla; cada forma da taxa fixa traz sua explicação; e há o aviso de conferir as taxas na fonte oficial.
- **RF-M006-07** — O detalhe mostra todos os campos e a autoria. O menu tem Editar, Definir como padrão, Arquivar ou Reativar e Excluir. "Definir como padrão" não aparece no atual nem em arquivado.

## 5. Regras

Do web, sem mudança: RN-006-01 a RN-006-14. As centrais:

- comissão + imposto + margem deve ser menor que 100%;
- salvar um canal o configura, mesmo com zeros, e ele não volta a "Não configurado";
- os parâmetros são um só registro: duas pessoas editando categorias diferentes também geram conflito;
- só há um canal padrão; arquivar ou excluir o padrão deixa o sistema sem nenhum;
- arquivado pode ser editado, mas não pode ser o padrão; não configurado pode;
- reativar com nome já usado é recusado.

Próprias do aplicativo:

- **RN-M006-01** — A manutenção geral é informação de apoio no detalhe da impressora. Se não puder ser lida, o detalhe abre do mesmo jeito, com o texto da 004: "Usa o valor geral de manutenção."
- **RN-M006-02** — Falha ao verificar o canal ou a impressora padrão afeta só o item correspondente de "Falta configurar".

### O que falta para simular

| Item | Aparece quando | Atalho |
| --- | --- | --- |
| Tarifa de energia | vazia | Energia, na tarifa |
| Manutenção geral | o modo escolhido não tem valor | Manutenção, no primeiro campo vazio do modo |
| Valor da hora de trabalho | vazio | Mão de obra |
| Canal padrão | não há | lista de canais |
| Taxas do canal *nome* | o padrão não está configurado | edição dele, na comissão |
| *Dados que faltam* da *impressora* | a padrão está incompleta | edição dela, no primeiro campo que falta |

O último item vem do design e não existe no web (§8, ponto 1). Outros canais não configurados aparecem só na contagem da RF-M006-09, porque não impedem simular.

## 6. Telas

| Tela | Rota | Design |
| --- | --- | --- |
| Configurações | `/settings` | [Configuracoes](../../../../../design-controla-fluxo-3d/telas/6-cadastros/Configuracoes.png) |
| Energia | `/settings/energy` | [ConfigEnergia](../../../../../design-controla-fluxo-3d/telas/6-cadastros/ConfigEnergia.png) |
| Manutenção | `/settings/maintenance` | [ConfigManutencao](../../../../../design-controla-fluxo-3d/telas/6-cadastros/ConfigManutencao.png) |
| Mão de obra | `/settings/labor` | [ConfigMaoDeObra](../../../../../design-controla-fluxo-3d/telas/6-cadastros/ConfigMaoDeObra.png) |
| Produção | `/settings/production` | [ConfigProducao](../../../../../design-controla-fluxo-3d/telas/6-cadastros/ConfigProducao.png) |
| Canais | `/settings/channels` | [Canais](../../../../../design-controla-fluxo-3d/telas/6-cadastros/Canais.png) |
| Detalhe do canal | `/settings/channels/:id` | sem desenho: segue o detalhe da impressora |
| Novo canal | `/settings/channels/new` | mesma da edição |
| Editar canal | `/settings/channels/:id/edit` | [CanalEditar](../../../../../design-controla-fluxo-3d/telas/6-cadastros/CanalEditar.png) |

Os formulários aceitam `?focus=<campo>`. Ao salvar, voltam à tela que os abriu; canal novo abre o detalhe.

**Acrescentado ao design**, com os componentes existentes: observações em Energia e no canal; busca e filtro em Canais; aviso das taxas oficiais; autoria no fim de Configurações e no detalhe do canal.

Carregando, vazio, erro, conflito, registro excluído, falta de rede e saída sem salvar seguem a 003.

### Mensagens próprias

| Situação | Conteúdo |
| --- | --- |
| Valor vazio no resumo | Não configurado |
| Manutenção geral, em "Falta configurar" | Usada por impressoras sem manutenção própria. |
| Valor da hora, em "Falta configurar" | Necessário quando houver tempo de trabalho. |
| Sem canal padrão | Sem ele, escolha o canal e informe as taxas em cada simulação. |
| Padrão não pôde ser verificado | "Não foi possível verificar o canal padrão." (ou "a impressora padrão") e "Tentar novamente" |
| Data sem tarifa | Na tarifa: "Informe o valor do kWh ou apague a data." |
| Tarifa sem data | Na data: "Informe a data da atualização." |
| Orçamento sem os dois valores | `—` e "Informe o orçamento e as horas mensais." |
| Só orçamento ou só horas | No vazio: "Preencha o orçamento e as horas, ou deixe os dois vazios." |
| Horas zero | Informe um valor maior que zero. |
| Taxa, margem ou embalagem vazia | Preencha este campo. |
| Canal não configurado em edição | Este canal ainda não foi configurado. Digite 0 no que não se aplica. |
| Taxa fixa sem forma | Escolha como a taxa fixa é cobrada. |
| Soma | "Soma dos três" e o valor; só os percentuais já digitados; `—` se algum for inválido |
| Soma de 100% ou mais | Na margem: "A soma de comissão, imposto e margem deve ser menor que 100%." |
| Taxas oficiais | Confira as taxas na fonte oficial do canal. Elas podem mudar. |
| Nome repetido | No campo: "Já existe um registro com estes dados." |
| Reativar com nome repetido | Já existe um canal ativo com este nome. Renomeie um deles antes de reativar. |
| Nenhum canal ativo | "Nenhum canal ativo" e "Novo canal" |
| Arquivar | Nome e "Ele deixa de aparecer em novas simulações e vendas."; no padrão, também "O sistema fica sem canal padrão." |
| Excluir | Nome e "O canal não pode ser recuperado."; no padrão, também o aviso acima |
| Em uso | "… não pode ser excluído", "Ele está em uso. Você pode arquivá-lo: ele sai das escolhas e o histórico continua.", "Arquivar canal", se ativo, e "Voltar" |

## 7. Critérios de aceite

- **CA-M006-01** — Orçamento de R$ 60,00 e 300 h mostram R$ 0,20/h durante a digitação; 0 h é recusado.
- **CA-M006-02** — Comissão de 50%, imposto de 20% e margem de 30% são recusados; margem de 29,99% é aceita.
- **CA-M006-03** — Editar energia no aplicativo e mão de obra no web ao mesmo tempo gera conflito para o segundo.
- **CA-M006-04** — Canal salvo com taxas zero deixa de ser "Não configurado" nos dois sistemas.
- **CA-M006-05** — Alternar o modo de manutenção e salvar mantém os valores do outro.
- **CA-M006-06** — *Em parte:* o formulário aberto por um atalho volta à tela de origem, que relê os dados. O retorno à simulação é provado na M008.
- **CA-M006-07** — Mudar a tarifa sugere hoje; uma data escolhida pela pessoa não é trocada; voltar ao valor salvo restaura a data salva; apagar a tarifa apaga a data.
- **CA-M006-08** — Impressora sem manutenção própria mostra "Geral, R$ 0,20/h", que muda quando o valor geral muda; com a própria, mostra a dela.
- **CA-M006-09** — Trocar o padrão deixa exatamente um; arquivar o padrão deixa nenhum, e a confirmação avisa.
- **CA-M006-10** — Taxa fixa de R$ 4,00 sem forma é recusada; taxa zero sem forma é aceita.
- **CA-M006-11** — Com tudo configurado, "Falta configurar" não aparece; se só a verificação do canal falhar, o resto do resumo funciona.
- **CA-M006-12** — Todas as telas funcionam em 360 px com a fonte em 200%.

## 8. Pontos confirmados em 28/12/2026

1. **Impressora em "Falta configurar".** O design a mostra; o web, não. Aparece só a impressora **padrão** incompleta.
2. **Canal em "Falta configurar".** O design mostra "Loja própria", que não é o padrão. Vale o web: só o canal padrão; os outros ficam na contagem.
3. **Embalagem do canal.** O web a mostra na lista; o design e a RF-M006-05, não. Aparece só no detalhe.

Não há pendência de requisito.
