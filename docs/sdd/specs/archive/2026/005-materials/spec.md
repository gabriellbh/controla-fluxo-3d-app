# 005 — Materiais e filamentos

**Status:** `completed` · **Arquivada em:** 28/12/2026 · **Depende de:** 003 · **Entrada:** [M005](../../../../../prompts/005-materials.md) · **Web:** [005](../../../../../web/sdd/specs/archive/2026/005-materials/spec.md)

## 1. Objetivo

Registrar uma compra de filamento na hora em que ela chega e obter o custo por grama.

## 2. Escopo

**Inclui:** rolos, tipos de material, custo padrão digitado ou copiado e a área Materiais em "Mais".

**Não inclui:** escolha do material na simulação (M008), saldo do rolo e foto da etiqueta (DM17).

Toda conta ativa pode tudo aqui. É o primeiro cadastro real: repete CA-M003-03, 04 e 06.

## 3. Dados

| Tipo de material | Obrigatório | Regra |
| --- | --- | --- |
| Nome | Sim | até 100 caracteres; único, sem diferenciar maiúsculas |
| Custo padrão por quilo | Não | de 0 a R$ 999.999.999.999; até 6 casas |

| Rolo | Obrigatório | Regra |
| --- | --- | --- |
| Tipo | Sim | escolher ou criar na hora |
| Peso do filamento (g) | Sim | maior que zero, até 999.999,99; 2 casas; sem o carretel |
| Preço | Sim | de 0 a R$ 999.999,99; 2 casas |
| Frete | Não | igual ao preço; vazio é gravado como zero |
| Marca, cor | Não | até 100 caracteres cada |
| Data da compra | Não | de 01/01/2000 até hoje, em São Paulo |
| Observações | Não | até 2.000 caracteres |

Texto perde os espaços das pontas; só espaços é vazio.

## 4. Requisitos funcionais

- **RF-M005-01** — Duas visões: **Rolos** e **Tipos**.
- **RF-M005-02** — Cada rolo mostra tipo, cor, marca, peso, custo total, custo por grama, "Comprado em" (ou "Cadastrado em", sem data de compra) e "Arquivado". Busca por marca ou cor.
  - Filtros: tipo e situação (ativos, arquivados, todos). Abre em ativos.
  - Ordem, na mesma folha: cadastro mais recente (inicial), menor e maior custo por grama, compra mais recente e mais antiga. Sem data fica no fim.
  - O botão mostra quantos filtros estão ativos. Ordem e "ativos" não contam.
- **RF-M005-03** — Novo rolo: tipo, peso, preço e frete primeiro; marca, cor, data e observações depois. Custo por quilo, por grama e total ficam fixos acima do botão, calculados a cada tecla.
- **RF-M005-04** — Criar tipo dentro do rolo, só com o nome. É salvo na hora e permanece mesmo que o rolo seja descartado (RN-005-12).
- **RF-M005-05** — Detalhe do rolo: "Editar" e "Usar como padrão" abaixo do valor; Duplicar, Arquivar ou Reativar e Excluir no menu.
- **RF-M005-06** — Lista de tipos com custo padrão, data e quantidade de rolos. Detalhe do tipo com custo, data, autoria e os 5 rolos mais recentes, "Ver todos os rolos", Editar e Excluir.
- **RF-M005-07** — "Usar como padrão" mostra o valor atual e o novo antes de confirmar.
- **RF-M005-08** — Duplicar abre um novo rolo preenchido, sem data de compra e ativo.
- **RF-M005-09** — "Materiais" aparece em "Mais".

## 5. Regras

- **RN-M005-01** — O cálculo durante a digitação usa `core/decimal_math.dart`.
- **RN-M005-02** — Título do rolo: tipo e cor, como digitada. Nas confirmações: tipo, marca e cor, separados por ` · `, sem as partes vazias.
- Do web, sem mudança: RN-005-01 a RN-005-12. As centrais:
  - total = preço + frete; por grama = total ÷ peso; por quilo = total × 1.000 ÷ peso. A divisão é sempre a **última** conta;
  - o custo copiado é gravado com 6 casas e não acompanha mudanças do rolo;
  - a data do custo padrão é do banco e só muda com o valor;
  - rolo arquivado pode ser editado, duplicado e usado como padrão;
  - tipo com rolos, inclusive arquivados, ou com potência em impressora não é excluído.

## 6. Telas

| Tela | Rota | Design |
| --- | --- | --- |
| Rolos | `/materials` | [Rolos](../../../../../design-controla-fluxo-3d/telas/6-cadastros/Rolos.png) |
| Novo rolo; duplicar | `/materials/new`, `?from=<id>` | [RoloNovo](../../../../../design-controla-fluxo-3d/telas/6-cadastros/RoloNovo.png) |
| Detalhe do rolo | `/materials/:id` | [RoloDetalhe](../../../../../design-controla-fluxo-3d/telas/6-cadastros/RoloDetalhe.png), [RoloMenu](../../../../../design-controla-fluxo-3d/telas/6-cadastros/RoloMenu.png) |
| Editar rolo | `/materials/:id/edit` | mesma de Novo rolo |
| Tipos | `/materials/types` | [TiposMaterial](../../../../../design-controla-fluxo-3d/telas/6-cadastros/TiposMaterial.png) |
| Novo e editar tipo | `/materials/types/new`, `/materials/types/:id/edit` | [TipoNovo](../../../../../design-controla-fluxo-3d/telas/6-cadastros/TipoNovo.png) |
| Detalhe do tipo | `/materials/types/:id` | **sem desenho**: valor principal, `CfKeyValue` e lista de rolos, como o detalhe do rolo |
| Escolher ou criar tipo | folha | **sem desenho**: lista com "Criar tipo" no fim, que troca a folha para o campo do nome |
| Filtros | folha | **sem desenho**: `CfChip` por grupo e rodapé com "Limpar" e "Ver rolos" |

Depois de salvar, abre o detalhe. Depois de excluir, volta à lista.

### Mensagens próprias

| Situação | Conteúdo |
| --- | --- |
| Sem rolo ativo | "Nenhum rolo ativo" e "Novo rolo" |
| Sem tipo | "Nenhum tipo de material" e "Novo tipo" |
| Sem peso ou preço válidos | `—` nos três custos e "Informe o peso e o preço." |
| Tipo não escolhido | Escolha o tipo de material. |
| Peso zero | Informe um valor maior que zero. |
| Data futura | A data de compra não pode ser futura. |
| Data antes de 2000 | Informe uma data a partir de 01/01/2000. |
| Acima do limite | Informe um valor até … |
| Nome de tipo repetido | No campo: "Já existe um registro com estes dados." |
| Tipo excluído durante o cadastro | No campo: "Este tipo foi excluído. Escolha outro." As opções são relidas |
| Tipos não carregam no formulário | Mensagem e "Tentar novamente"; o formulário não abre sem eles |
| Tipos não carregam no filtro | O filtro de tipo fica desativado; a lista funciona |
| Campo do custo padrão | "Usado quando nenhum rolo é escolhido na simulação. Equivale a R$ 0,1200/g." |
| Confirmar custo padrão | "Mudar o custo padrão de PLA?", valor atual → novo, "Vale para novas simulações. As salvas não mudam.", "Usar R$ 110,00/kg" |
| Tipo ainda sem custo padrão | Igual, com "Não informado" no lugar do valor atual |
| Rolo já é o padrão | No lugar do botão: "Este já é o custo padrão de PLA." |
| Arquivar rolo | "Arquivar PLA · Nortefil · Preto?" e "Ele deixa de aparecer em novas simulações." |
| Excluir | "O rolo não pode ser recuperado." ou "O tipo não pode ser recuperado." |
| Rolo em uso | "… não pode ser excluído", "Ele está em uso. Você pode arquivá-lo: ele sai das escolhas e o histórico continua.", "Arquivar rolo", se ativo, e "Voltar" |
| Tipo em uso | "Este tipo está em uso por rolos ou impressoras, inclusive arquivados, e não pode ser excluído." e "Voltar" |

## 7. Critérios de aceite

- **CA-M005-01** — 1.000 g, R$ 100,00 e frete de R$ 10,00 mostram R$ 110,00, R$ 0,1100/g e R$ 110,00/kg, durante a digitação.
- **CA-M005-02** — 750 g com total de R$ 100,00 mostram R$ 0,1333/g, e a função de custo devolve exatamente 100 para 750 g.
- **CA-M005-03** — Copiar o custo desse rolo grava `133.333333`, igual ao web.
- **CA-M005-04** — Tipo excluído por outra pessoa durante o cadastro: a tela explica e mantém o digitado.
- **CA-M005-05** — Rolo em uso não é excluído, e o aplicativo oferece arquivar.
- **CA-M005-06** — Duplicar não altera o original e abre sem data de compra.
- **CA-M005-07** — Data de hoje em São Paulo é aceita e a de amanhã é recusada, com o aparelho em outro fuso.
- **CA-M005-08** — Rolo e tipo salvos no aplicativo abrem no web com os mesmos valores, e o contrário também.
- **CA-M003-03, 04 e 06** — Com rolos reais: conflito nas duas ordens, modo avião e cadastro só com o leitor de tela.

## 8. Diferenças em relação ao design

Aprovadas no plano de 27/12/2026: tocar em um tipo abre o detalhe, e não o formulário; as três telas "sem desenho" usam os componentes existentes; a contagem de filtros aparece no botão.

**Proposta a conferir na aprovação desta spec:** a cor aparece como foi digitada ("PLA Preto"); o design a mostra em minúsculas ("PLA preto"). Mudar a caixa alteraria nomes próprios de cor.
