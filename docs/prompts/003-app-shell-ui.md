# M003 — Navegação, interface e padrões comuns

**Depende de:** M001, M002 e **design aprovado**. **Web:** 003. **Decisões:** DM7, DM8, DM12.

## Objetivo

Definir a navegação e os comportamentos que todas as telas compartilham, para que as próximas specs não os repitam.

## Regras do web que valem

RN-003-01 a RN-003-06, RF-003-07, RF-003-12 a RF-003-15, RF-003-17 e os formatos da 003.

## Navegação

- **RF-M003-01** — Barra inferior com **Início, Simulações, Vendas, Produtos e Mais**. "Mais" reúne Relatórios, Materiais, Impressoras, Configurações e a conta.
- **RF-M003-02** — Cada aba guarda a própria pilha e a posição da rolagem. Tocar na aba atual volta ao topo dela.
- **RF-M003-03** — O gesto e o botão de voltar do sistema fecham primeiro a folha ou o diálogo, depois a tela, e nunca descartam um formulário alterado sem perguntar.
- **RF-M003-04** — Formulários abrem em tela cheia, sem a barra inferior, com a ação principal fixa acima do teclado.
- **RF-M003-05** — As rotas usam os mesmos caminhos do web (`/sales/:id`, `/simulations/new`). Registro excluído mostra tela amigável com volta à lista.
- **RF-M003-06** — Área ainda não implementada não aparece, nem na barra nem em "Mais". Com uma só aba, a barra não é exibida. Até a M012, `/` leva à primeira aba disponível.

## Aparência

- **RF-M003-07** — Tema único construído com os tokens do design aprovado. Nenhuma tela define cor ou tamanho por conta própria.
- **RF-M003-08** — Funcionar a partir de 360 px de largura e com a fonte do sistema em até 200%, sem cortar valor.
- **RF-M003-09** — Ter uma galeria interna de componentes, só no ambiente de desenvolvimento, com todos os estados.

## Listas

- **RF-M003-10** — Carregar 20 por vez ao rolar, com busca e filtros no banco. Puxar para atualizar recomeça da primeira página.
- **RF-M003-11** — Filtros abrem em folha inferior. Mostrar quantos estão ativos, resumi-los na lista e permitir limpar.
- **RF-M003-12** — Busca espera uma pausa na digitação; resposta de busca antiga não substitui a nova.
- **RF-M003-13** — Filtros e rolagem são mantidos ao abrir e fechar um detalhe. Fechar o aplicativo os descarta.
- **RF-M003-14** — Falha ao carregar mais itens mantém os já exibidos e oferece nova tentativa no fim da lista.

## Formulários

- **RF-M003-15** — Campos de dinheiro, percentual, peso e potência abrem teclado numérico com separador decimal e aceitam colar `1.234,56` e `1234,56`, com a mesma interpretação do web. O ponto **digitado** vira vírgula, porque o teclado de um aparelho em inglês só oferece o ponto. No texto colado, ponto só separa milhares, e `1234.56` é recusado, como no web.
- **RF-M003-16** — Duração tem horas e minutos separados. Data usa o seletor do sistema, com a opção de limpar quando opcional.
- **RF-M003-17** — O teclado oferece avançar entre campos, e o campo em edição nunca fica coberto.
- **RF-M003-18** — Tocar em um campo decimal preenchido seleciona o conteúdo, para digitar por cima.

## Conexão e dados

- **RF-M003-19** — Sem rede, mostrar faixa de aviso. Dados já carregados continuam visíveis, marcados como possivelmente desatualizados.
- **RF-M003-20** — Ao voltar do segundo plano após 30 segundos ou mais, atualizar a tela visível, sem mexer em formulário aberto.
- **RF-M003-21** — Conflito mostra "Outra pessoa alterou este registro", com as opções de recarregar ou continuar vendo o que foi digitado, sem salvar.

## Regras

- **RN-M003-01** — Item repetido entre páginas, por mudança de dados durante a rolagem, aparece uma só vez.
- **RN-M003-02** — O formulário guarda os valores e a versão da abertura. Atualização em segundo plano não os troca.
- **RN-M003-03** — Enquanto salva, o botão fica bloqueado e a tela não fecha.
- **RN-M003-04** — Sucesso usa aviso breve; erro fica na tela até ser resolvido.
- **RN-M003-05** — Vibração e animação são discretas, nunca o único aviso, e respeitam "reduzir movimento".
- **RN-M003-06** — Rascunho é guardado por conta, no armazenamento privado do aparelho. É apagado ao salvar, ao descartar e ao sair da conta. Na saída com rascunho, avisar.
- **RN-M003-07** — Retomar rascunho usa os cadastros **atuais** para o que era sugerido e mantém o digitado, como um formulário que ficou aberto (RN-008-06).

## Acessibilidade

- **RNF-M003-01** — Contraste WCAG AA e área de toque de 48 × 48.
- **RNF-M003-02** — Uso completo com VoiceOver e TalkBack: rótulo em todo controle, valores lidos por inteiro ("vinte e oito reais e quarenta"), erros anunciados e ordem de leitura lógica.
- **RNF-M003-03** — Toda ação por gesto existe também em botão ou menu.

## Critérios de aceite

- **CA-M003-01** — As oito áreas do web são alcançadas em até dois toques a partir do Início.
- **CA-M003-02** — Digitar `1234,5` mostra `R$ 1.234,50` e grava 1234,50, também com o aparelho em inglês.
- **CA-M003-03** — Web e aplicativo abrem o mesmo registro; o segundo a salvar recebe aviso de conflito, nas duas ordens.
- **CA-M003-04** — Em modo avião, salvar não mostra sucesso e mantém o digitado.
- **CA-M003-05** — O sistema encerra o aplicativo com um formulário de simulação aberto, e o rascunho é oferecido na volta.
- **CA-M003-06** — Um cadastro é concluído só com o leitor de tela, nos dois sistemas.
- **CA-M003-07** — Em 360 px e fonte em 200%, nenhum valor é cortado.
- **CA-M003-08** — Formatos iguais aos do web para a mesma lista de valores, inclusive negativos, `—` e `R$ 0,1100/g`.

**Onde cada critério é provado por inteiro:** aqui não há cadastro real nem todas as áreas. A base é provada com um formulário de amostra, só no desenvolvimento. CA-M003-03, 04 e 06 são repetidos na M005; CA-M003-05, na M008; e CA-M003-01, na M013, a última das oito áreas.

## Pontos confirmados em 27/12/2026

- Rascunho só em simulação e venda (DM17). Os outros formulários só perguntam se é para descartar.
- As 13 decisões de [`decisoes.md`](../design-controla-fluxo-3d/decisoes.md) estão aprovadas.
