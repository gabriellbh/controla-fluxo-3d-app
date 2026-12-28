# 004 — Impressoras

**Status:** `completed` · **Arquivada em:** 28/12/2026 · **Depende de:** 003 e 005 · **Entrada:** [M004](../../../../../prompts/004-printers.md) · **Web:** [004](../../../../../web/sdd/specs/archive/2026/004-printers/spec.md)

## 1. Objetivo

Consultar e manter as impressoras pelo celular, com os dados que o cálculo usa.

## 2. Escopo

**Inclui:** lista, detalhe, criação, edição, padrão, arquivamento, exclusão, potência por material e a área Impressoras em "Mais".

**Não inclui:** valor geral de manutenção (M006), sugestão de potência e retorno à simulação (M008).

Toda conta ativa pode tudo aqui. A A1 Mini e os tipos iniciais já existem no banco.

## 3. Dados

| Campo | Obrigatório | Regra |
| --- | --- | --- |
| Nome | Sim | até 100 caracteres; único entre as não arquivadas, sem diferenciar maiúsculas |
| Fabricante, modelo | Não | até 100 caracteres cada |
| Valor de aquisição | Para simular | de 0 a R$ 9.999.999.999,99; 2 casas |
| Vida útil (h) | Para simular | inteiro de 1 a 999.999 |
| Potência padrão (W) | Para simular | maior que zero, até 999.999,99; 2 casas |
| Potência por material (W) | Não | uma por tipo; mesma faixa |
| Potência máxima (W) | Não | mesma faixa; maior ou igual a **todas** as anteriores |
| Potência em standby (W) | Não | de 0 a 999.999,99; 2 casas |
| Manutenção por hora | Não | de 0 a R$ 999.999,9999; 4 casas; vazio usa o valor geral |
| Observações | Não | até 2.000 caracteres |

**Completa** é a que tem valor de aquisição, vida útil e potência padrão. Zero no valor conta como informado.

## 4. Requisitos funcionais

- **RF-M004-01** — Cada linha mostra nome, modelo, potência padrão, depreciação por hora, "Padrão", "Completa", "Incompleta" ou "Arquivada" e o que falta.
  - Busca por nome, fabricante e modelo.
  - Filtros: cadastro (todas, completas, incompletas) e situação (ativas, arquivadas, todas). Abre em ativas.
  - Ordem, na mesma folha: nome (inicial) e potência padrão, nos dois sentidos.
- **RF-M004-02** — O detalhe mostra todos os campos da §3, a depreciação, a potência por material, o que falta e a autoria. O menu tem Editar, Definir como padrão, Arquivar ou Reativar e Excluir. "Definir como padrão" não aparece na atual nem em arquivada.
- **RF-M004-03** — Formulário em três grupos: identificação; custo e vida útil; potência e manutenção. A depreciação aparece a cada tecla.
- **RF-M004-04** — Um campo opcional de potência para cada tipo existente.
- **RF-M004-05** — "Completar cadastro" abre o formulário no primeiro campo que falta. A abertura a partir da simulação é da M008.
- **RF-M004-06** — Aviso de estimativas enquanto `has_estimated_power` for verdadeiro (RF-004-09).
- **RF-M004-07** — "Impressoras" em "Mais", com "1 cadastro incompleto" ou "N cadastros incompletos". Sem nenhum, ou se a contagem falhar: "Potência e depreciação". Arquivadas não contam.

## 5. Regras

Do web, sem mudança: RN-004-01 a RN-004-09. As centrais:

- depreciação por hora = valor de aquisição ÷ vida útil; faltando um, não informada;
- só há uma padrão; arquivar ou excluir a padrão deixa o sistema sem nenhuma;
- arquivada pode ser editada, mas não pode ser a padrão; incompleta pode;
- reativar com nome já usado é recusado;
- máxima e standby são informativas e não entram no custo.

## 6. Telas

| Tela | Rota | Design |
| --- | --- | --- |
| Lista | `/printers` | [Impressoras](../../../../../design-controla-fluxo-3d/telas/6-cadastros/Impressoras.png), com busca e filtro como em Rolos |
| Detalhe | `/printers/:id` | [ImpressoraDetalhe](../../../../../design-controla-fluxo-3d/telas/6-cadastros/ImpressoraDetalhe.png), [ImpressoraMenu](../../../../../design-controla-fluxo-3d/telas/6-cadastros/ImpressoraMenu.png) |
| Nova | `/printers/new` | mesma da edição |
| Editar | `/printers/:id/edit`, `?focus=<campo>` | [ImpressoraEditar](../../../../../design-controla-fluxo-3d/telas/6-cadastros/ImpressoraEditar.png) |

**Acrescentado ao design**, com os componentes existentes:

- detalhe: fabricante, modelo, potência máxima, standby, observações, autoria e aviso de estimativas;
- formulário: fabricante e modelo em Identificação; standby, manutenção e observações em Potência e manutenção.

PETG com 95 W, nas imagens, é exemplo. O valor inicial do banco é 75 W.

### Mensagens próprias

| Situação | Conteúdo |
| --- | --- |
| Nenhuma ativa | "Nenhuma impressora ativa" e "Nova impressora" |
| Faltam dados | "Falta valor de aquisição e vida útil. Sem eles, as simulações com esta impressora não mostram o preço." e "Completar cadastro" |
| Estimativas | Estimativas iniciais. Ajuste-as conforme o consumo da sua impressora. |
| Depreciação sem os dois valores | `—` e "Informe o valor de aquisição e a vida útil." |
| Manutenção vazia | Usa o valor geral de manutenção. |
| Vida útil ou potência zero | Informe um valor maior que zero. |
| Vida útil com casas | Use um número inteiro. |
| Acima do limite | Informe um valor até … |
| Máxima menor que uma média | No campo da máxima: "A potência máxima deve ser maior ou igual às potências médias." |
| Nome repetido | No campo: "Já existe um registro com estes dados." |
| Reativar com nome repetido | "Já existe uma impressora ativa com este nome. Renomeie uma delas antes de reativar." |
| Tipos não carregam no formulário | Mensagem e "Tentar novamente"; o formulário não abre sem eles |
| Tipo excluído durante o cadastro | No topo: "O tipo Nylon foi excluído. Apague a potência dele para salvar." O campo continua visível até ser apagado |
| Arquivar | Nome e "Ela deixa de aparecer em novas simulações."; na padrão, também "O sistema fica sem impressora padrão." |
| Excluir | Nome e "A impressora não pode ser recuperada."; na padrão, também o aviso acima |
| Em uso | "… não pode ser excluída", "Ela está em uso. Você pode arquivá-la: ela sai das escolhas e o histórico continua.", "Arquivar impressora", se ativa, e "Voltar" |

O texto de uso é neutro porque a impressora também pode estar ligada a um produto; o design fala só em simulações.

## 7. Critérios de aceite

- **CA-M004-01** — A impressora salva no aplicativo aparece no web com os mesmos valores, inclusive as potências por material, e o contrário também.
- **CA-M004-02** — R$ 2.400,00 e 6.000 h mostram R$ 0,40/h durante a digitação.
- **CA-M004-03** — Impressora em uso não é excluída, e o aplicativo oferece arquivar.
- **CA-M004-04** — Potência máxima menor que a de um material é recusada junto ao campo.
- **CA-M004-05** — "Completar cadastro" na A1 Mini põe o foco no valor de aquisição; preenchidos os dois campos, ela fica Completa.
- **CA-M004-06** — Trocar a padrão deixa exatamente uma; arquivar a padrão deixa nenhuma, e a confirmação avisa.
- **CA-M004-07** — Mudar só o nome mantém o aviso de estimativas; mudar uma potência o remove.
- **CA-M004-08** — Tipo excluído durante o cadastro mostra a mensagem com o nome e mantém o digitado.

## 8. Pontos confirmados

Diferenças em relação ao design, no plano aprovado em 27/12/2026. Não há pendência de requisito.
