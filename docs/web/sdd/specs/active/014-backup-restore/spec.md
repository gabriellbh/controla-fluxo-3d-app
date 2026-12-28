# 014 — Backup e importação JSON

**Status:** `planned` · **Spec aprovada em:** 25/12/2026 · **Depende de:** 002, 004 a 006 e 008 a 012 (arquivadas) · **Entrada:** [`docs/prompts/specs/014-backup-restore.md`](../../../../prompts/specs/014-backup-restore.md)

## 1. Objetivo

Guardar uma cópia dos dados do sistema em um arquivo e conseguir voltar a ela. O plano gratuito do Supabase não tem backup automático.

## 2. Escopo

**Inclui:** exportação completa em JSON, importação que substitui tudo, lembrete de 7 dias e revisão do README sobre a cópia do banco e das fotos.

| Entra no arquivo | Não entra |
| --- | --- |
| Parâmetros gerais e canais | Logins, e-mails, senhas, sessões e situação das contas |
| Impressoras e potências, tipos de material e rolos | Chaves e variáveis de ambiente |
| Simulações e materiais, com retratos | Arquivos de fotos (D11) |
| Categorias, produtos, materiais e histórico de custos | Registro das exportações |
| Vendas e itens | |
| Nome e identificador de quem criou ou alterou os registros | |

**Fora desta versão:** exportação agendada, mesclar dados, importar só uma parte, criptografar o arquivo e guardar o arquivo no servidor.

**Resolve:** P12. **Não altera** requisitos de specs arquivadas.

## 3. Pessoas e permissões

| Ação | Usuário ativo | Conta desativada ou excluída | Visitante |
| --- | --- | --- | --- |
| Ver a última exportação | Sim | Não | Não |
| Exportar | Sim | Não | Não |
| Validar e importar | Sim | Não | Não |

Não há papéis (D4): qualquer usuário ativo pode substituir os dados de todos. As regras valem no banco, não só na tela.

## 4. Requisitos funcionais

### Exportar

- **RF-014-01** — Em Configurações → Backup, exportar tudo em um arquivo JSON com data e hora de São Paulo no nome, como `backup-controla-fluxo-3d_2026-12-25_14-30.json`.
- **RF-014-02** — O arquivo contém identificação do sistema, versão da estrutura, data, contagem por tipo e verificação de integridade.
- **RF-014-03** — Antes de baixar, avisar que o arquivo contém dados comerciais e nomes de usuários, não inclui fotos e deve ser guardado em local seguro.
- **RF-014-04** — Mostrar data e autor da última exportação e lembrar após 7 dias sem uma nova (RN-014-13).

### Importar

- **RF-014-05** — Validar o arquivo por completo antes de alterar qualquer dado do sistema.
- **RF-014-06** — Mostrar data, versão e quantidade por tipo do arquivo ao lado das quantidades atuais.
- **RF-014-07** — Informar que a importação substitui todos os dados atuais, para todos os usuários, e não mescla.
- **RF-014-08** — Antes de confirmar, oferecer a exportação dos dados atuais, sem perder o arquivo já validado.
- **RF-014-09** — Exigir que a pessoa digite `SUBSTITUIR`.
- **RF-014-10** — Ao terminar, mostrar a quantidade restaurada por tipo e atualizar as telas.
- **RF-014-11** — Em arquivo inválido, listar os problemas com o tipo e o registro afetado (RN-014-16).

### Backup completo do banco

- **RF-014-12** — O README explica como copiar e restaurar o banco e as fotos, quando usar cada opção e o que cada uma preserva.

## 5. Tela

Uma página, `/settings/backup`, como terceira aba de Configurações, com as áreas **Exportar** e **Importar**.

| Situação | Conteúdo |
| --- | --- |
| Última exportação | "Última exportação: 18/12/2026 às 14:30, por Ana." |
| Nunca exportado | "Nenhum backup foi exportado ainda." |
| Falha ao ler a última exportação | Mensagem e "Tentar novamente"; exportar e importar continuam disponíveis |
| Aviso de exportação | "O arquivo contém dados comerciais e nomes de usuários. Não inclui fotos. Guarde-o em local seguro." |
| Exportando | Botão desabilitado e "Gerando backup…", com o andamento |
| Exportado | Aviso "Backup gerado." |
| Falha ao exportar | Mensagem e "Tentar novamente"; nenhum arquivo é baixado |
| Validando | "Validando o arquivo…", com o andamento e "Cancelar" |
| Arquivo recusado | Título com o motivo e lista de problemas; "Escolher outro arquivo" |
| Arquivo válido | Data e versão, tabela de quantidades (tipo, arquivo, atual), avisos e "Exportar dados atuais" |
| Fotos ausentes | "3 produtos ficarão sem foto, porque os arquivos não existem nesta instalação." |
| Confirmação | "Esta ação substitui todos os dados do sistema, para todos os usuários, e não pode ser desfeita." Campo "Digite SUBSTITUIR para confirmar" |
| Importando | "Importando… Não feche esta página." |
| Dados mudaram | "Os dados do sistema mudaram depois da validação." Mostra as quantidades novas e pede a confirmação de novo |
| Importado | "Backup importado." e a quantidade por tipo |
| Falha na importação | "A importação falhou. Nenhum dado foi alterado." e "Tentar novamente" |
| Sem resposta na importação | "Não foi possível confirmar se a importação terminou. Confira os dados antes de tentar de novo." |
| Endereço sem HTTPS, fora de `localhost` | "O backup exige HTTPS ou localhost." Exportar e importar ficam desabilitados |

**Mensagens de recusa**

| Motivo | Mensagem |
| --- | --- |
| Acima de 50 MB | "O arquivo deve ter até 50 MB." |
| Não é JSON | "O arquivo não é um JSON válido." |
| Outro sistema | "O arquivo não é um backup deste sistema." |
| Versão mais nova | "Este backup foi criado por uma versão mais nova. Atualize o sistema para importá-lo." |
| Integridade | "O arquivo foi alterado ou está corrompido." |
| Dados inválidos | "O arquivo tem problemas e não pode ser importado." |

**Lembrete no Dashboard:** "O último backup tem 9 dias." ou "Nenhum backup foi exportado ainda.", com link para a página.

## 6. Regras

- **RN-014-01** — A exportação representa um único momento, mesmo com outro usuário gravando.
- **RN-014-02** — A importação é aplicada por inteiro, ou os dados anteriores permanecem.
- **RN-014-03** — Validar formato, versão, integridade, campos obrigatórios e desconhecidos, limites, identificadores repetidos, vínculos, unicidade, contagens e as somas entre registros e itens.
- **RN-014-04** — Identificadores, datas, autoria, números de venda e retratos são preservados. Nada é recalculado.
- **RN-014-05** — Decimais mantêm toda a precisão; no arquivo, todo número de registro é texto.
- **RN-014-06** — Versão antiga suportada é convertida. Versão mais nova é recusada. Esta spec cria a versão 1.
- **RN-014-07** — Autor que não existe nesta instalação entra só com o nome, sem acesso. Se já existe, vale o nome atual.
- **RN-014-08** — Importar não cria, remove nem altera logins, e não muda o acesso de nenhuma conta.
- **RN-014-09** — Produtos voltam a usar as fotos que ainda existam. Sem o arquivo, ficam sem foto, e o resumo informa quantos.
- **RN-014-10** — A numeração de vendas continua após o maior número já usado, na instalação ou no arquivo.
- **RN-014-11** — Se algum dado mudar depois da validação, avisar e pedir nova confirmação.
- **RN-014-12** — O arquivo não é confiável: nenhum conteúdo dele é executado nem define tabela ou coluna fora da lista do sistema. O limite é 50 MB.
- **RN-014-13** — O lembrete vale para toda a instalação. Aparece a partir de 7 dias da última exportação, ou se nunca houve uma e já existem simulações, produtos ou vendas.
- **RN-014-14** — A exportação só é registrada depois que o arquivo está completo no navegador. O sistema não tem como saber se ele foi salvo.
- **RN-014-15** — A versão interna de cada registro sobe na importação, para que um formulário aberto antes receba o aviso de conflito em vez de sobrescrever o dado restaurado.
- **RN-014-16** — A lista mostra até 50 problemas e informa quantos ficaram de fora. Limites e unicidade conferidos pelo banco são listados para o primeiro tipo com problema.
- **RN-014-17** — Fotos que ficarem sem produto após a importação não são apagadas.
- **RN-014-18** — A integridade detecta corrupção, não autoria: quem edita o arquivo pode refazer a verificação. O conteúdo ainda precisa cumprir todas as regras do banco.
- **RN-014-19** — Dados enviados para uma validação abandonada são apagados na próxima exportação ou importação da mesma pessoa e, para as demais, após 24 horas.

## 7. Requisitos não funcionais

- **RNF-014-01** — WCAG AA, uso completo por teclado e uso em 360 px. Andamento e resultado são anunciados ao leitor de tela.
- **RNF-014-02** — A CSP não é afrouxada, e nenhuma dependência é adicionada.
- **RNF-014-03** — Um arquivo de 50 MB é exportado, validado e importado sem passar do limite de 60 s da API em cada chamada (P32).
- **RNF-014-04** — Durante a importação, consultas continuam respondendo; gravações esperam.

## 8. Critérios de aceite

- **CA-014-01** — Exportar, alterar dados e importar devolve o estado exportado, com os mesmos totais, datas e autores.
- **CA-014-02** — Um backup restaura todos os dados incluídos em um projeto Supabase vazio.
- **CA-014-03** — Arquivo corrompido, de outro sistema ou com vínculo inexistente é recusado sem mudar nada.
- **CA-014-04** — Falha no meio da importação mantém os dados anteriores.
- **CA-014-05** — Sem digitar `SUBSTITUIR`, a importação não começa.
- **CA-014-06** — Um arquivo de versão anterior é convertido (com versão simulada nos testes, porque a 1 é a primeira); um de versão futura é recusado.
- **CA-014-07** — O arquivo não contém e-mails, senhas, chaves nem tokens.
- **CA-014-08** — Um custo de `10,202105` permanece igual.
- **CA-014-09** — Exportação com mais de 1.000 vendas contém todos os registros.
- **CA-014-10** — Uma venda gravada durante a exportação aparece com todos os itens ou não aparece.
- **CA-014-11** — Um registro alterado por outra pessoa depois da validação impede a importação até nova confirmação.
- **CA-014-12** — Com a venda 40 na instalação e a 25 como maior do arquivo, a próxima venda é a 41.
- **CA-014-13** — Um formulário aberto antes da importação recebe conflito ao salvar, mesmo se o registro tinha a mesma versão no arquivo.
- **CA-014-14** — Conta desativada e visitante não exportam, não validam nem importam.
- **CA-014-15** — Um autor sem conta aparece pelo nome no registro restaurado e não consegue entrar.
- **CA-014-16** — Com 6 dias e 23 horas da última exportação não há lembrete; com 7 dias, há.

## 9. Decisões confirmadas em 25/12/2026

1. Qualquer usuário ativo importa (§3).
2. Autor sem conta entra como perfil excluído, só com o nome (RN-014-07).
3. A versão interna sobe na importação (RN-014-15).
4. O lembrete é da instalação e aparece no Dashboard e em Backup (RN-014-13).
5. Fotos sem produto ficam no Storage (RN-014-17).
6. A estrutura começa na versão 1; a conversão é testada com versão simulada (CA-014-06).
7. Itens fora desta versão (§2).

## 10. Detalhes incluídos ao escrever, confirmados em 25/12/2026

1. O arquivo leva os nomes dos autores, porque a RN-014-07 depende deles, mas nunca os e-mails.
2. Quem nunca exportou só vê o lembrete quando já há dados (RN-014-13).
3. A página exige HTTPS ou `localhost`, porque o navegador só calcula a integridade nesses endereços.
4. Até 50 problemas listados (RN-014-16) e descarte após 24 horas (RN-014-19).
5. Um perfil que falte a um **login existente** entra como desativado, e não como excluído, para `user enable` continuar funcionando.
6. Textos da §5.
