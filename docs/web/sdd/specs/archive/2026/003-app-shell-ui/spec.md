# 003 — Navegação, interface e padrões comuns

**Status:** `completed` · **Arquivada em:** 23/12/2026 · **Propostas aprovadas em:** 23/12/2026 · **Depende de:** 001 e 002 (arquivadas) · **Entrada:** [`docs/prompts/specs/003-app-shell-ui.md`](../../../../../prompts/specs/003-app-shell-ui.md)

## 1. Objetivo

Definir a estrutura visual e os comportamentos que todas as telas compartilham, para que as próximas specs não os repitam.

## 2. Escopo

**Inclui:** menu, cabeçalho, página não encontrada, formatos, campos com máscara, base de listagem e de formulário, avisos e controle de autoria e de edição simultânea.

**Não inclui:** cadastros, indicadores e gráficos (004 a 014), tema escuro, logotipo, papéis de usuário e uso offline.

**Relação com as anteriores**

- **001:** o status de conexão deixa de aparecer em qualquer endereço e fica só no Início, até a 012. O aviso no login não muda.
- **002:** o cabeçalho provisório é substituído. Login, sessão expirada, troca de conta, saída e troca de senha mantêm o comportamento.
- **002, plano §2:** a autoria deixa de ser obrigatória (`not null`), por causa dos registros iniciais (RN-003-06).

## 3. Pessoas e permissões

| Ação | Usuário ativo | Conta desativada ou excluída | Visitante |
| --- | --- | --- | --- |
| Abrir qualquer área do menu | Sim | Não | Não |
| Ver quem criou e alterou um registro | Sim | Não | Não |
| Definir autoria, datas ou versão de um registro | Não; o banco define | Não | Não |

Não há papéis (D4). O bloqueio vale no banco (D27); o menu é só navegação.

## 4. Requisitos funcionais

### Navegação

Ordem: **Dashboard, Simulações, Produtos, Vendas, Relatórios, Materiais, Impressoras, Configurações**.

- **RF-003-01** — Menu lateral no desktop e recolhível no celular, com o item atual destacado.
- **RF-003-02** — O cabeçalho mostra o título da página, a ação principal e o menu do usuário.
- **RF-003-03** — O Dashboard é a página inicial após o login.
- **RF-003-04** — Endereço inexistente ou registro excluído mostra página amigável com caminho de volta.
- **RF-003-18** — Área ainda não implementada mostra "Em construção". *(Incluído no planejamento.)*

### Aparência

- **RF-003-05** — Visual limpo e profissional, no estilo de painéis SaaS e financeiros, com cards, tabelas e gráficos. Os gráficos chegam com a 012.
- **RF-003-06** — Funcionar a partir de 360 px. No celular, tabelas viram cartões ou rolam dentro da própria área, sem rolagem lateral da página.
- **RF-003-07** — Lucro e prejuízo são diferenciados por sinal, texto ou ícone, e não só por cor.
- **RF-003-08** — Uso por teclado, foco visível, rótulo em todos os campos e contraste adequado.

### Formatos

| Tipo | Exibição | Regra |
| --- | --- | --- |
| Dinheiro | `R$ 1.234,56` | Duas casas; negativo com sinal: `-R$ 1.234,56`. |
| Custo por grama | `R$ 0,1100/g` | Quatro casas. |
| Percentual | `12,50%` | Duas casas; o usuário digita `12,5`, não `0,125`. |
| Peso | `1.250 g` | Até duas casas, só quando necessário. |
| Energia | `0,440 kWh` | Três casas. |
| Tempo | `5 h 30 min` | Parte zerada é omitida: `5 h`, `30 min`; zero é `0 min`. |
| Data | `23/12/2026` | Fuso `America/Sao_Paulo`. |
| Não informado | `—` | Lido como "não informado"; nunca `0`. |

- **RF-003-09** — Campos monetários e percentuais têm máscara e aceitam colar `1.234,56` e `1234,56`.

### Listagens

- **RF-003-10** — Toda listagem tem busca ou filtros pertinentes, ordenação e paginação. Totais e filtros consideram todos os registros, não só a página visível.
- **RF-003-11** — Os filtros ficam no endereço: atualizar, voltar ou compartilhar o link preserva a consulta.
- **RF-003-12** — Quatro situações: carregando, erro com "Tentar novamente", vazio sem registros (com ação para criar) e vazio por filtro (com ação para limpar).

### Formulários

- **RF-003-13** — Indicar campos obrigatórios e mostrar o erro junto ao campo, em linguagem simples.
- **RF-003-14** — Ao falhar, manter o que foi digitado e levar o foco ao primeiro erro.
- **RF-003-15** — Impedir envio duplicado enquanto salva.
- **RF-003-16** — Avisar ao sair com alterações não salvas.
- **RF-003-17** — Confirmar ações destrutivas com o nome do registro e a consequência. Confirmar sucesso com aviso breve.

## 5. Requisitos não funcionais

- **RNF-003-01** — WCAG AA: texto com contraste 4,5:1; bordas de campo, ícones e foco, 3:1.
- **RNF-003-02** — Ao trocar de página, o foco vai ao conteúdo, e o título da aba muda.
- **RNF-003-03** — Cada área é carregada sob demanda, mantendo menu e cabeçalho visíveis.
- **RNF-003-04** — A política de segurança de conteúdo da 001 não é afrouxada.

## 6. Regras

- **RN-003-01** — Cada registro tem identificador estável, datas de criação e alteração e nome de quem criou e alterou.
- **RN-003-02** — Se outro usuário alterou o registro depois que a tela foi aberta, o salvamento é interrompido com aviso e opção de recarregar. O sistema não sobrescreve em silêncio.
- **RN-003-03** — Uma operação que grava várias informações é concluída por inteiro ou não é gravada.
- **RN-003-04** — Só há confirmação de sucesso depois que o Supabase confirmar a gravação.
- **RN-003-05** — Textos são exibidos como texto, sem interpretar HTML digitado.
- **RN-003-06** — Registro criado pela instalação não tem autor e aparece como "Sistema". *(Incluído no planejamento.)*

### Leitura de números digitados

| Entrada | Resultado |
| --- | --- |
| `1234,5`, `1.234,50`, `R$ 1.234,50` | 1234,50 |
| `1.234` | 1234: ponto só separa milhares |
| `1234.56`, `1.23,4` | Recusado: "Use vírgula para as casas decimais." |
| Texto não numérico | Recusado: "Informe um número válido." |
| Mais casas que o campo permite | Recusado: "Use até N casas decimais."; nunca arredonda em silêncio |
| Negativo onde não é permitido | Recusado: "Informe um valor maior ou igual a zero." |
| Vazio | Não informado, diferente de zero |

Padrão de casas: 2 em dinheiro, percentual e peso. Cada spec pode mudar o limite do próprio campo.

**Tempo:** horas são inteiras ≥ 0; minutos, de 0 a 59 ("Use minutos de 0 a 59."). As duas partes vazias significam não informado; uma só vazia vale zero.

## 7. Telas

| Área | Endereço | Conteúdo nesta spec |
| --- | --- | --- |
| Dashboard | `/` | Em construção e status de conexão |
| Simulações | `/simulations` | Em construção |
| Produtos | `/products` | Em construção |
| Vendas | `/sales` | Em construção |
| Relatórios | `/reports` | Em construção |
| Materiais | `/materials` | Em construção |
| Impressoras | `/printers` | Em construção |
| Configurações | `/settings` | Em construção |
| Trocar senha | `/account/password` | Inalterado, fora do menu lateral |
| Não encontrada | qualquer outro | "Página não encontrada" e "Voltar ao início" |

Endereço interno a uma área, como `/products/123`, mantém o item dela destacado quando existir; até lá, cai em "Página não encontrada".

### Situações

| Situação | Conteúdo |
| --- | --- |
| Lista carregando | Skeleton; ao trocar de página, os dados anteriores ficam visíveis até chegarem os novos |
| Lista com erro | Mensagem e "Tentar novamente", mantendo os filtros |
| Lista vazia | "Nenhum registro ainda" e ação de criar |
| Lista vazia por filtro | "Nenhum resultado para os filtros" e "Limpar filtros" |
| Página além do fim | Vai para a última página existente |
| Registro inexistente | "Registro não encontrado" e volta à lista |
| Salvando | Botão desativado com texto de progresso |
| Falha ao salvar | Mensagem no campo ou no topo; nada digitado se perde |
| Sem conexão | "Não foi possível conectar ao banco de dados."; nunca indica que salvou |
| Conflito | "Outra pessoa alterou este registro." com "Recarregar" e "Continuar na tela" |
| Registro excluído durante a edição | "Este registro foi excluído." e volta à lista |

- No conflito, "Recarregar" descarta o digitado e traz a versão atual. "Continuar na tela" só fecha o aviso, para consulta ou cópia; salvar de novo repete o conflito.
- Filtro ou ordenação inválidos no endereço são ignorados, sem erro.
- Mudar filtro ou ordenação volta à primeira página.

## 8. Critérios de aceite

- **CA-003-01** — As oito áreas são acessíveis pelo menu no desktop e em tela de 360 px.
- **CA-003-02** — Digitar `1234,5` em campo monetário mostra `R$ 1.234,50` e salva 1234,50.
- **CA-003-03** — Filtrar uma lista e atualizar a página mantém o filtro.
- **CA-003-04** — Dois usuários abrem o mesmo registro; o segundo a salvar recebe aviso de conflito.
- **CA-003-05** — Sem conexão, nenhuma tela indica que salvou.
- **CA-003-06** — Um cadastro pode ser concluído usando só o teclado.

Ainda não há cadastro. CA-003-02 a CA-003-06 são provados aqui com uma tela de teste, que não vai para a imagem, e com uma tabela de teste no banco. **A spec 004 deve repetir os cinco com impressoras reais.**

## 9. Pontos confirmados

1. Nome "Controla Fluxo 3D" em texto, sem logotipo, e só tema claro.
2. As oito áreas entram no menu desde já, com página provisória.
3. Conflito detectado por número de versão do registro.
4. Registro inicial sem autor, exibido como "Sistema".
5. Critérios sem cadastro real provados com telas de teste e repetidos na 004.

Não há pendência de requisito. As pendências técnicas estão no [`plan.md`](plan.md#10-pendências-técnicas).
