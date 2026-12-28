# M001 — Fundação e ambientes

**Depende de:** nenhuma. **Web:** 001. **Decisões:** DM1 a DM6, DM9, DM13, DM14.

## Objetivo

Ter o aplicativo rodando em iOS e Android, conectado ao Supabase do sistema web, com a estrutura pronta para as demais specs.

## Escopo

**Inclui:** projeto base, ambientes, cliente Supabase, erros, decimais, paginação, verificação de conexão, testes e integração contínua.

**Não inclui:** login (M002), telas de negócio, publicação (M015) e qualquer mudança no banco.

## Requisitos funcionais

### Projeto

- **RF-M001-01** — Criar o projeto Flutter com a estrutura do [README](README.md#estrutura), Android e iOS. As versões mínimas dos sistemas são definidas no planejamento.
- **RF-M001-02** — Ter um comando para cada verificação: formatar, analisar, testar e gerar código. A análise não aceita aviso.
- **RF-M001-03** — Executar análise e testes a cada envio ao repositório.

### Ambientes

- **RF-M001-04** — Oferecer dois ambientes, desenvolvimento e produção, com nome, ícone e identificador distintos, instaláveis lado a lado.
- **RF-M001-05** — Receber URL e chave pública no build, por arquivo que não entra no Git. Fornecer um exemplo comentado, sem valores reais.
- **RF-M001-06** — Interromper o build ou a abertura se faltar valor ou se a chave não for pública (`sb_publishable_`), dizendo qual corrigir.
- **RF-M001-07** — No desenvolvimento, usar o Supabase local do repositório web. Endereço sem HTTPS só é aceito nesse ambiente.

### Base comum

- **RF-M001-08** — Converter toda falha em erro próprio, com código e mensagem segura em pt-BR, conforme o [contrato](supabase-contract.md#erros).
- **RF-M001-09** — Se o Supabase não responder, mostrar "Não foi possível conectar ao banco de dados", com nova tentativa e a orientação de verificar se o projeto está pausado.
- **RF-M001-10** — Se faltar tabela ou função no banco, mostrar "O banco de dados precisa ser atualizado. Fale com o administrador." Só a área afetada é bloqueada.
- **RF-M001-11** — Ter leitura paginada e leitura completa conforme o contrato. A completa falha inteira se os dados mudarem no meio (D80).

## Regras

- **RN-M001-01** — A chave secreta e a conexão do banco nunca entram no aplicativo, no repositório nem na integração contínua.
- **RN-M001-02** — Decimais entram e saem como texto; a conversão existe em um só lugar. `double` é proibido para dinheiro, peso, potência e percentual, e a análise ou um teste acusa o uso. Exceção: medida e posição na tela, no tema e nos componentes visuais, como a fração de 0 a 1 de `CfPriceRuler`, `CfProfitLedger` e `CfCostBars`.
- **RN-M001-03** — Requisição tem tempo limite. Leitura pode ser repetida automaticamente em falha de rede; **gravação nunca**.
- **RN-M001-04** — Gravação sem resposta tem resultado desconhecido. A tela diz isso e orienta a conferir antes de repetir, para não duplicar a venda.
- **RN-M001-05** — Logs de produção não trazem dados de negócio, e-mail, token nem corpo de requisição.

## Critérios de aceite

- **CA-M001-01** — Clonar o repositório, preencher o arquivo de ambiente e executar um comando abre o aplicativo nos dois sistemas.
- **CA-M001-02** — `10.202105` e um valor com mais dígitos do que o `double` suporta são lidos e regravados idênticos, por tabela e por função (PM1).
- **CA-M001-03** — Uma busca pela chave secreta no pacote gerado não encontra nada, e usar uma no ambiente é recusado.
- **CA-M001-04** — Com o Supabase parado, o aplicativo abre, informa e volta a funcionar com "Tentar novamente".
- **CA-M001-05** — Cada código da tabela de erros tem teste, e nenhum texto original chega à tela.

## Pontos confirmados em 27/12/2026

- Identificador: `br.com.controle3d`, com `.dev` no desenvolvimento (DM15).
- Integração contínua: GitHub Actions (DM16).
