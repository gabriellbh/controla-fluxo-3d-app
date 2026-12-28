# 003 — Navegação, interface e padrões comuns

**Status:** `completed` · **Arquivada em:** 28/12/2026 · **Depende de:** 001, 002 e design aprovado em 27/12/2026 · **Entrada:** [M003](../../../../../prompts/003-app-shell-ui.md) · **Web:** [003](../../../../../web/sdd/specs/archive/2026/003-app-shell-ui/spec.md)

## 1. Objetivo

Definir a navegação e os comportamentos que todas as telas compartilham, para que as próximas specs não os repitam.

## 2. Escopo

**Inclui:** tema, componentes do design, casca com abas, "Mais", formatos, campos, bases de lista e de formulário, conflito, conexão, guarda de rascunho e galeria.

**Não inclui:** cadastros (004 a 006), rascunho em uso real (M008 e M011), gráfico (M013), tema escuro e tablet (DM12).

**Relação com a 002:** as telas de login, senha e sessão expirada passam para o tema, sem mudar o comportamento. "Mais" deixa de ser provisória.

Valem do web: RN-003-01 a RN-003-06, RF-003-07, RF-003-12 a RF-003-15, RF-003-17 e os formatos.

## 3. Navegação

- **RF-M003-01** — Barra inferior na ordem **Início, Simulações, Vendas, Produtos, Mais**. "Mais" reúne Relatórios, Materiais, Impressoras, Configurações e a conta.
- **RF-M003-02** — Cada aba guarda a pilha e a rolagem. Tocar na aba atual volta à primeira tela dela; se já estiver nela, ao topo.
- **RF-M003-03** — Voltar fecha primeiro a folha ou o diálogo, depois a tela, e nunca descarta formulário alterado sem perguntar. Vale para o gesto e para o botão do Android.
- **RF-M003-04** — Formulário em tela cheia, sem a barra, com fechar à esquerda e a ação principal fixa acima do teclado.
- **RF-M003-05** — Rotas com os caminhos do web. `/more` é a única nova. Endereço desconhecido e registro excluído têm tela própria, com volta.
- **RF-M003-06** — Área não implementada não aparece, nem na barra nem em "Mais". Com uma só aba, a barra não é exibida. Até a M012, `/` leva à primeira aba disponível.

Consequência: ao fim desta spec, o aplicativo mostra só "Mais", com a conta e, no desenvolvimento, a galeria. Materiais entra na 005, e Impressoras, na 004.

## 4. Aparência

- **RF-M003-07** — Tema único, com os [tokens](../../../../../design-controla-fluxo-3d/tokens.md). Nenhuma tela define cor ou tamanho.
- **RF-M003-08** — A partir de 360 px e com fonte em até 200%, sem cortar valor. Limites de ampliação: valor principal 150%, cabeçalho 140%, barra 115%.
- **RF-M003-09** — Galeria com todos os componentes e estados, só no desenvolvimento.

### Formatos

| Tipo | Exibição | Regra |
| --- | --- | --- |
| Dinheiro | `R$ 1.234,56`, `-R$ 1.234,56` | 2 casas |
| Custo por grama | `R$ 0,1100/g` | 4 casas |
| Custo por quilo | `R$ 110,00/kg` | 2 casas |
| Custo por hora | `R$ 0,40/h`, `R$ 0,3333/h` | 2 a 4 casas |
| Tarifa | `R$ 0,95/kWh` | 2 a 6 casas |
| Percentual | `12,50%` | 2 casas |
| Peso, potência | `1.250 g`, `80 W` | até 2 casas, só quando necessário |
| Energia | `0,440 kWh` | 3 casas |
| Vida útil | `6.000 h` | inteiro |
| Tempo | `5 h 30 min`, `5 h`, `0 min` | parte zerada é omitida |
| Data | `23/12/2026` | São Paulo; data sem hora não muda de dia |
| Não informado | `—` | lido "não informado" |

Arredondamento na exibição: meio para longe do zero, como no web.

## 5. Listas

- **RF-M003-10** — 20 por vez ao rolar; busca e filtros no banco. Puxar recomeça da primeira página.
- **RF-M003-11** — Filtros em folha. Mostrar quantos estão ativos, resumi-los quando não houver resultado e permitir limpar.
- **RF-M003-12** — A busca espera 400 ms sem digitar. Resposta antiga nunca substitui a nova.
- **RF-M003-13** — Filtros e rolagem mantidos ao abrir e fechar um detalhe; descartados ao fechar o aplicativo.
- **RF-M003-14** — Falha ao carregar mais mantém os itens e oferece nova tentativa no fim.

| Situação | Conteúdo |
| --- | --- |
| Carregando | Blocos cinza no lugar das linhas |
| Vazia | Título e texto da área, com a ação de criar |
| Vazia por filtro | "Nenhum … com esses filtros", o resumo e "Limpar filtros" |
| Erro | "Não foi possível carregar …", "Verifique sua conexão e tente de novo." e "Tentar novamente" |
| Atualizando | Os itens continuam visíveis |

## 6. Formulários

- **RF-M003-15** — Dinheiro, percentual, peso e potência com teclado numérico. Colar `1.234,56` e `1234,56` funciona.
  - O ponto **digitado** vira vírgula; em campo inteiro, é ignorado.
  - No texto **colado**, vale a leitura do web: ponto só separa milhares, e `1234.56` é recusado.
  - Ao sair do campo, o valor ganha separador de milhar e as casas do campo. Ao entrar, perde o separador de milhar.
- **RF-M003-16** — Duração em horas e minutos. Data em calendário pt-BR, com "Limpar" quando opcional.
- **RF-M003-17** — O teclado oferece avançar, e o campo em edição nunca fica coberto.
- **RF-M003-18** — Entrar em um decimal preenchido seleciona o conteúdo.
- **RF-M003-22** — Erro junto ao campo, com o foco levado ao primeiro. Campo opcional é marcado "(opcional)"; os demais são obrigatórios. *(Do web: RF-003-13 e RF-003-14.)*

| Entrada recusada | Mensagem |
| --- | --- |
| `1234.56` ou `1.23,4` | Use vírgula para as casas decimais. |
| Não numérica | Informe um número válido. |
| Casas demais | Use até N casas decimais. |
| Negativa | Informe um valor maior ou igual a zero. |
| Zero onde não pode | Informe um valor maior que zero. |
| Minutos acima de 59 | Use minutos de 0 a 59. |

Horas e minutos vazios são "não informado"; um só vazio vale zero.

### Situações

| Situação | Conteúdo | Design |
| --- | --- | --- |
| Salvando | Botão bloqueado, com andamento; a tela não fecha | — |
| Falha | "O … não foi salvo. O que você digitou continua aqui." e "Tentar salvar de novo" | [FalhaSalvar](../../../../../design-controla-fluxo-3d/telas/7-acesso-e-estados/FalhaSalvar.png) |
| Resultado desconhecido | Diálogo: não sabemos se foi salvo; ver a lista ou voltar ao formulário | [ResultadoDesconhecido](../../../../../design-controla-fluxo-3d/telas/7-acesso-e-estados/ResultadoDesconhecido.png) |
| Conflito | "Outra pessoa alterou este registro", "Recarregar" e "Continuar vendo" | [Conflito](../../../../../design-controla-fluxo-3d/telas/7-acesso-e-estados/Conflito.png) |
| Excluído durante a edição | "Este registro foi excluído." e volta à lista | — |
| Sair alterado | "Sair sem salvar?", "Continuar editando" e "Descartar e sair" | [SairSemSalvar](../../../../../design-controla-fluxo-3d/telas/7-acesso-e-estados/SairSemSalvar.png) |
| Registro inexistente | "… não existe mais", "Pode ter sido excluído por outra pessoa." e volta à lista | [DetalheInexistente](../../../../../design-controla-fluxo-3d/telas/7-acesso-e-estados/DetalheInexistente.png) |

## 7. Conexão e dados

- **RF-M003-19** — Sem rede, faixa abaixo do cabeçalho: "Sem conexão. Os dados podem estar desatualizados."; em formulário, "Sem conexão. Para salvar, conecte o aparelho." O já carregado continua visível.
- **RF-M003-20** — Ao voltar do segundo plano após 30 segundos ou mais, atualizar a tela visível, sem mexer em formulário.
- **RF-M003-21** — No conflito, "Recarregar" traz a versão atual e descarta o digitado; "Continuar vendo" só fecha o aviso, e salvar de novo repete o conflito.

## 8. Regras

- **RN-M003-01** — Item repetido entre páginas aparece uma só vez.
- **RN-M003-02** — O formulário guarda os valores e a versão da abertura.
- **RN-M003-03** — Enquanto salva, o botão fica bloqueado e a tela não fecha.
- **RN-M003-04** — Sucesso em aviso breve; erro fica até ser resolvido.
- **RN-M003-05** — Vibração e animação discretas, nunca o único aviso, e respeitam "reduzir movimento".
- **RN-M003-06** — Rascunho por conta, na área privada. Apagado ao salvar, descartar e sair da conta; ao sair com rascunho, avisar. Só simulação e venda (DM17).
- **RN-M003-07** — Retomar rascunho usa os cadastros **atuais** para o que era sugerido e mantém o digitado. *(Aplicada na M008.)*

## 9. Acessibilidade

- **RNF-M003-01** — Contraste AA e toque de 48 × 48.
- **RNF-M003-02** — Uso completo com VoiceOver e TalkBack: rótulo em todo controle, valor lido por inteiro, erro anunciado e ordem lógica.
- **RNF-M003-03** — Toda ação por gesto existe em botão ou menu. "Atualizar" também aparece para o leitor de tela.

## 10. Critérios de aceite

| ID | Critério | Provado aqui | Por inteiro | Resultado em 28/12/2026 |
| --- | --- | --- | --- | --- |
| CA-M003-01 | As oito áreas do web em até dois toques a partir do Início | lista de áreas com áreas falsas | M013 | Automatizado, com áreas falsas (`shell_test`). Não visto em aparelho |
| CA-M003-02 | Digitar `1234,5` mostra `R$ 1.234,50` e grava 1234,50, também com o aparelho em inglês | sim | aqui | Automatizado com o aparelho em `en_US` (`fields_test`). Digitação em aparelho: verificada pelo usuário (Android e iOS) |
| CA-M003-03 | Conflito entre web e aplicativo, nas duas ordens | formulário de amostra | 005 | Automatizado no formulário de amostra (`record_form_test`). Contra o web real: 005 |
| CA-M003-04 | Em modo avião, salvar não mostra sucesso e mantém o digitado | formulário de amostra | 005 | Automatizado com falha simulada (`record_form_test`). Modo avião em aparelho: verificado pelo usuário (Android e iOS) |
| CA-M003-05 | O sistema encerra o aplicativo, e o rascunho é oferecido na volta | gravação e leitura do rascunho | M008 | Gravação e leitura automatizadas (`file_draft_store_test`). Oferta na volta: M008 |
| CA-M003-06 | Cadastro concluído só com leitor de tela | formulário de amostra | 005 | Rótulos, alvos, contraste e cadastro só por ações de acessibilidade (`record_form_test`). TalkBack e VoiceOver: verificados pelo usuário |
| CA-M003-07 | Em 360 px e fonte em 200%, nenhum valor cortado | todos os componentes | cada spec | Automatizado em 360 px e 200% (`gallery_test`, `record_form_test`). Não conferido à parte em aparelho |
| CA-M003-08 | Formatos iguais aos do web para a mesma lista | sim | aqui | Automatizado contra vetores do `format.ts` do web (`formats_test`) |

## 11. Pontos confirmados

As 13 [decisões do design](../../../../../design-controla-fluxo-3d/decisoes.md) e rascunho só em simulação e venda, em 27/12/2026. A regra do ponto digitado resolve a diferença entre a M003 e o web: um teclado em inglês só oferece o ponto. Não há pendência de requisito.
