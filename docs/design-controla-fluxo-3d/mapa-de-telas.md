# Mapa de telas

As rotas são as do web (RF-M003-05). `/more` é a única nova. A coluna **Leva a** vem dos links do protótipo.

| Transição | Como se comporta |
| --- | --- |
| Troca de aba | Sem animação. Cada aba guarda a pilha e a rolagem. |
| Empilha na aba | Transição padrão do sistema, com a barra inferior. |
| Tela cheia, de baixo | Sobe por cima da barra inferior. Fechar à esquerda. |
| Folha inferior | 240 ms, com fundo escurecido. |
| Diálogo | Aparecimento padrão do sistema. |

## Telas principais

| Tela | Rota | Transição | Spec | Leva a |
| --- | --- | --- | --- | --- |
| [Início](telas/1-principais/Main.png) | `/` | Troca de aba | M012 | Detalhe da venda, Venda pendente, Venda cancelada, Detalhe da simulação, Detalhe · em análise, Relatórios · produtos, Backup, Início · criar |
| [Início · criar](telas/1-principais/InicioCriar.png) | `/` | Folha inferior | M012 | Detalhe da venda, Venda pendente, Venda cancelada, Detalhe da simulação, Detalhe · em análise, Relatórios · produtos, Backup, Nova simulação, Registrar venda · produto, Novo produto |
| [Nova simulação](telas/1-principais/NovaSimulacao.png) | `/simulations/new` | Tela cheia, de baixo | M008 | Sair da simulação, Nova simulação · material, Comparar canais, Detalhe · em análise, Detalhe da simulação, Testar um preço, Energia, Formulário da impressora |
| [Nova simulação · teclado aberto](telas/1-principais/NovaSimulacaoTeclado.png) | `/simulations/new` | Estado da mesma tela | M008 | Sair da simulação, Testar um preço, Comparar canais, Energia, Formulário da impressora |
| [Nova simulação · resultado](telas/1-principais/NovaSimulacaoResultado.png) | `/simulations/new` | Folha inferior | M008 | Sair da simulação, Nova simulação · material, Comparar canais, Detalhe · em análise, Detalhe da simulação, Testar um preço, Energia, Formulário da impressora |
| [Nova simulação · dados faltando](telas/1-principais/NovaSimulacaoFalta.png) | `/simulations/new` | Folha inferior | M008 | Sair da simulação, Nova simulação · material, Comparar canais, Detalhe · em análise, Detalhe da simulação, Testar um preço, Energia, Formulário da impressora |
| [Nova simulação · campo ajustado](telas/1-principais/NovaSimulacaoAjustado.png) | `/simulations/new` | Estado da mesma tela | M008 | Sair da simulação, Nova simulação · material, Comparar canais, Detalhe · em análise, Detalhe da simulação, Testar um preço, Energia, Formulário da impressora |
| [Detalhe da venda](telas/1-principais/VendaDetalhe.png) | `/sales/:id` | Empilha na aba | M011 | Editar venda, Duplicar venda, Cancelar venda, Venda · rateio do item, Venda · rateio do chaveiro |
| [Venda · rateio do item](telas/1-principais/VendaRateio.png) | `/sales/:id` | Folha inferior | M011 | Editar venda, Duplicar venda, Cancelar venda, Venda · rateio do chaveiro, Detalhe da venda |
| [Venda · rateio do chaveiro](telas/1-principais/VendaRateioChaveiro.png) | `/sales/:id` | Folha inferior | M011 | Editar venda, Duplicar venda, Cancelar venda, Venda · rateio do item, Detalhe da venda |
| [Registrar venda · produto](telas/1-principais/RegistrarVenda.png) | `/sales/new` | Tela cheia, de baixo | M011 | Início, Sair da venda, Venda registrada |
| [Registrar venda · dois itens](telas/1-principais/RegistrarVendaItens.png) | `/sales/new` | Segundo passo da mesma tela | M011 | Início, Sair da venda, Venda registrada |
| [Registrar venda · conta completa](telas/1-principais/RegistrarVendaConta.png) | `/sales/new` | Folha inferior | M011 | Início, Sair da venda, Venda registrada |
| [Registrar venda · prejuízo](telas/1-principais/RegistrarVendaPrejuizo.png) | `/sales/new` | Diálogo | M011 | Início, Sair da venda, Venda registrada |

## Simulações

| Tela | Rota | Transição | Spec | Leva a |
| --- | --- | --- | --- | --- |
| [Lista de simulações](telas/2-simulacoes/Simulacoes.png) | `/simulations` | Troca de aba | M009 | Comparar · escolher simulações, Nova simulação, Simulações · filtros, Listas · ordenação, Detalhe da simulação, Detalhe · em análise |
| [Simulações · filtros](telas/2-simulacoes/SimulacaoFiltros.png) | `/simulations` | Folha inferior | M009 | Comparar · escolher simulações, Nova simulação, Listas · ordenação, Detalhe da simulação, Detalhe · em análise |
| [Listas · ordenação](telas/2-simulacoes/Ordenar.png) | `/simulations` | Folha inferior | M009 | Comparar · escolher simulações, Nova simulação, Simulações · filtros, Detalhe da simulação, Detalhe · em análise |
| [Detalhe da simulação](telas/2-simulacoes/SimulacaoDetalhe.png) | `/simulations/:id` | Empilha na aba | M009 | Detalhe · mais ações, Novo produto, Nova simulação, Atualizar parâmetros, Testar um preço, Comparar canais, Detalhe do produto |
| [Detalhe · em análise](telas/2-simulacoes/SimulacaoDetalheAnalise.png) | `/simulations/:id` | Empilha na aba | M009 | Detalhe · mais ações, Detalhe da simulação, Nova simulação, Testar um preço, Comparar canais |
| [Detalhe · mais ações](telas/2-simulacoes/SimulacaoMenu.png) | `/simulations/:id` | Folha inferior | M009 | Novo produto, Nova simulação, Atualizar parâmetros, Testar um preço, Comparar canais, Detalhe do produto, Detalhe da simulação, Detalhe · em análise, Comparar · escolher simulações, Confirmar exclusão |
| [Salvar · escolher situação](telas/2-simulacoes/SimulacaoSalvar.png) | `/simulations/new` | Folha inferior | M008 | Detalhe · mais ações, Novo produto, Nova simulação, Testar um preço, Comparar canais, Detalhe do produto, Detalhe da simulação, Detalhe · em análise |
| [Nova simulação · material](telas/2-simulacoes/SimulacaoMaterial.png) | `/simulations/new` | Folha inferior | M008 | Sair da simulação, Comparar canais, Detalhe · em análise, Detalhe da simulação, Testar um preço, Energia, Formulário da impressora, Nova simulação, Novo rolo |
| [Comparar canais](telas/2-simulacoes/SimulacaoCanais.png) | /simulations/new ou /simulations/:id | Tela cheia sobre a atual | M008 | Nova simulação · resultado |
| [Testar um preço](telas/2-simulacoes/SimulacaoTestarPreco.png) | /simulations/new ou /simulations/:id | Tela cheia sobre a atual | M008 | Nova simulação · resultado |
| [Comparar · escolher simulações](telas/2-simulacoes/SimulacaoSelecionar.png) | `/simulations` | Modo de seleção da lista | M009 | Lista de simulações, Comparar simulações |
| [Comparar simulações](telas/2-simulacoes/SimulacaoComparar.png) | `/simulations/compare` | Empilha na aba | M009 | Lista de simulações |
| [Atualizar parâmetros](telas/2-simulacoes/SimulacaoAtualizar.png) | `/simulations/:id/edit` | Tela cheia, de baixo | M009 | Detalhe da simulação, Nova simulação |

## Produtos

| Tela | Rota | Transição | Spec | Leva a |
| --- | --- | --- | --- | --- |
| [Lista de produtos](telas/3-produtos/Produtos.png) | `/products` | Troca de aba | M010 | Novo produto, Produtos · filtros, Listas · ordenação, Detalhe do produto |
| [Produtos · filtros](telas/3-produtos/ProdutoFiltros.png) | `/products` | Folha inferior | M010 | Novo produto, Listas · ordenação, Detalhe do produto, Categorias |
| [Detalhe do produto](telas/3-produtos/ProdutoDetalhe.png) | `/products/:id` | Empilha na aba | M010 | Produto · mais ações, Registrar venda · produto, Recalcular custo, Detalhe da simulação |
| [Produto · mais ações](telas/3-produtos/ProdutoMenu.png) | `/products/:id` | Folha inferior | M010 | Registrar venda · produto, Recalcular custo, Detalhe da simulação, Detalhe do produto, Novo produto, Exclusão recusada · produto |
| [Novo produto](telas/3-produtos/ProdutoNovo.png) | `/products/new` | Tela cheia, de baixo | M010 | Sair sem salvar, Novo produto · foto, Detalhe do produto |
| [Novo produto · foto](telas/3-produtos/ProdutoFoto.png) | `/products/new` | Folha inferior | M010 | Sair sem salvar, Detalhe do produto, Novo produto, Novo produto · com foto |
| [Novo produto · com foto](telas/3-produtos/ProdutoComFoto.png) | `/products/new` | Estado da mesma tela | M010 | Sair sem salvar, Novo produto · foto, Novo produto, Detalhe do produto |
| [Recalcular custo](telas/3-produtos/ProdutoRecalcular.png) | `/products/:id` | Tela cheia, de baixo | M010 | Detalhe do produto |
| [Categorias](telas/3-produtos/Categorias.png) | `/products/categories` | Empilha na aba | M010 | — |

## Vendas

| Tela | Rota | Transição | Spec | Leva a |
| --- | --- | --- | --- | --- |
| [Lista de vendas](telas/4-vendas/Vendas.png) | `/sales` | Troca de aba | M011 | Registrar venda · produto, Vendas · filtros, Detalhe da venda, Venda pendente, Venda cancelada |
| [Vendas · filtros](telas/4-vendas/VendaFiltros.png) | `/sales` | Folha inferior | M011 | Registrar venda · produto, Detalhe da venda, Venda pendente, Venda cancelada |
| [Venda pendente](telas/4-vendas/VendaPendente.png) | `/sales/:id` | Empilha na aba | M011 | Concluir venda pendente, Editar venda, Cancelar venda, Detalhe do produto |
| [Venda cancelada](telas/4-vendas/VendaCancelada.png) | `/sales/:id` | Empilha na aba | M011 | Duplicar venda, Confirmar exclusão, Detalhe do produto |
| [Concluir venda pendente](telas/4-vendas/VendaConcluir.png) | `/sales/:id` | Tela cheia, de baixo | M011 | Venda pendente, Venda registrada |
| [Cancelar venda](telas/4-vendas/VendaCancelar.png) | `/sales/:id` | Diálogo | M011 | Editar venda, Duplicar venda, Venda · rateio do item, Venda · rateio do chaveiro, Venda cancelada, Detalhe da venda |
| [Venda registrada](telas/4-vendas/VendaRegistrada.png) | `/sales/:id` | Aviso breve sobre o detalhe | M011 | Editar venda, Duplicar venda, Cancelar venda, Venda · rateio do item, Venda · rateio do chaveiro |
| [Editar venda](telas/4-vendas/VendaEditar.png) | `/sales/:id/edit` | Tela cheia, de baixo | M011 | Início, Sair da venda, Detalhe da venda, Venda registrada |
| [Duplicar venda](telas/4-vendas/VendaDuplicar.png) | `/sales/new` | Tela cheia, de baixo | M011 | Início, Sair da venda, Venda registrada |

## Relatórios

| Tela | Rota | Transição | Spec | Leva a |
| --- | --- | --- | --- | --- |
| [Relatórios · resumo e evolução](telas/5-relatorios/RelatorioResumo.png) | `/reports` | Empilha na aba | M013 | Relatórios · exportar CSV, Relatórios · produtos, Relatórios · canais, Relatórios · sugerido × praticado, Relatórios · período e filtros, Relatórios · evolução em tabela |
| [Relatórios · evolução em tabela](telas/5-relatorios/RelatorioTabela.png) | `/reports` | Estado da mesma tela | M013 | Relatórios · exportar CSV, Relatórios · resumo e evolução, Relatórios · produtos, Relatórios · canais, Relatórios · sugerido × praticado, Relatórios · período e filtros |
| [Relatórios · produtos](telas/5-relatorios/RelatorioProdutos.png) | `/reports/products` | Troca de visão, mantém filtros | M013 | Relatórios · exportar CSV, Relatórios · resumo e evolução, Relatórios · canais, Relatórios · sugerido × praticado, Relatórios · período e filtros, Listas · ordenação |
| [Relatórios · canais](telas/5-relatorios/RelatorioCanais.png) | `/reports/channels` | Troca de visão, mantém filtros | M013 | Relatórios · exportar CSV, Relatórios · resumo e evolução, Relatórios · produtos, Relatórios · sugerido × praticado, Relatórios · período e filtros, Listas · ordenação |
| [Relatórios · sugerido × praticado](telas/5-relatorios/RelatorioPrecos.png) | `/reports/prices` | Troca de visão, mantém filtros | M013 | Relatórios · exportar CSV, Relatórios · resumo e evolução, Relatórios · produtos, Relatórios · canais, Relatórios · período e filtros |
| [Relatórios · período e filtros](telas/5-relatorios/RelatorioFiltros.png) | `/reports` | Folha inferior | M013 | Relatórios · exportar CSV, Relatórios · resumo e evolução, Relatórios · produtos, Relatórios · canais, Relatórios · sugerido × praticado |
| [Relatórios · exportar CSV](telas/5-relatorios/RelatorioExportar.png) | `/reports` | Folha inferior | M013 | Relatórios · resumo e evolução, Relatórios · produtos, Relatórios · canais, Relatórios · sugerido × praticado, Relatórios · período e filtros, Relatórios · gerando arquivo |
| [Relatórios · gerando arquivo](telas/5-relatorios/RelatorioGerando.png) | `/reports` | Folha inferior | M013 | Relatórios · exportar CSV, Relatórios · resumo e evolução, Relatórios · produtos, Relatórios · canais, Relatórios · sugerido × praticado, Relatórios · período e filtros |

## Mais e cadastros

| Tela | Rota | Transição | Spec | Leva a |
| --- | --- | --- | --- | --- |
| [Mais](telas/6-cadastros/Mais.png) | `/more` | Troca de aba | M003 | Relatórios · resumo e evolução, Materiais · rolos, Impressoras, Configurações, Trocar senha, Sair da conta |
| [Materiais · rolos](telas/6-cadastros/Rolos.png) | `/materials` | Empilha na aba | M005 | Novo rolo, Materiais · tipos, Detalhe do rolo |
| [Detalhe do rolo](telas/6-cadastros/RoloDetalhe.png) | `/materials/:id` | Empilha na aba | M005 | Materiais · rolos, Rolo · mais ações, Novo rolo, Usar como custo padrão |
| [Rolo · mais ações](telas/6-cadastros/RoloMenu.png) | `/materials/:id` | Folha inferior | M005 | Materiais · rolos, Novo rolo, Usar como custo padrão, Detalhe do rolo, Exclusão recusada · rolo |
| [Usar como custo padrão](telas/6-cadastros/RoloPadrao.png) | `/materials/:id` | Diálogo | M005 | Materiais · rolos, Rolo · mais ações, Novo rolo, Materiais · tipos, Detalhe do rolo |
| [Materiais · tipos](telas/6-cadastros/TiposMaterial.png) | `/materials/types` | Troca de visão | M005 | Tipo de material, Materiais · rolos |
| [Tipo de material](telas/6-cadastros/TipoNovo.png) | `/materials/types/:id/edit` | Tela cheia, de baixo | M005 | Materiais · tipos |
| [Novo rolo](telas/6-cadastros/RoloNovo.png) | `/materials/new` | Tela cheia, de baixo | M005 | Materiais · rolos, Detalhe do rolo |
| [Impressoras](telas/6-cadastros/Impressoras.png) | `/printers` | Empilha na aba | M004 | Formulário da impressora, Detalhe da impressora |
| [Detalhe da impressora](telas/6-cadastros/ImpressoraDetalhe.png) | `/printers/:id` | Empilha na aba | M004 | Impressoras, Impressora · mais ações, Formulário da impressora |
| [Impressora · mais ações](telas/6-cadastros/ImpressoraMenu.png) | `/printers/:id` | Folha inferior | M004 | Impressoras, Formulário da impressora, Detalhe da impressora, Exclusão recusada · impressora |
| [Formulário da impressora](telas/6-cadastros/ImpressoraEditar.png) | `/printers/:id/edit` | Tela cheia, de baixo | M004 | Impressoras, Detalhe da impressora |
| [Configurações](telas/6-cadastros/Configuracoes.png) | `/settings` | Empilha na aba | M006 | Formulário da impressora, Formulário de canal, Energia, Manutenção, Mão de obra, Produção, Canais de venda, Backup |
| [Energia](telas/6-cadastros/ConfigEnergia.png) | `/settings/energy` | Tela cheia, de baixo | M006 | Configurações |
| [Manutenção](telas/6-cadastros/ConfigManutencao.png) | `/settings/maintenance` | Tela cheia, de baixo | M006 | Configurações |
| [Mão de obra](telas/6-cadastros/ConfigMaoDeObra.png) | `/settings/labor` | Tela cheia, de baixo | M006 | Configurações |
| [Produção](telas/6-cadastros/ConfigProducao.png) | `/settings/production` | Tela cheia, de baixo | M006 | Configurações |
| [Canais de venda](telas/6-cadastros/Canais.png) | `/settings/channels` | Empilha na aba | M006 | Configurações, Formulário de canal |
| [Formulário de canal](telas/6-cadastros/CanalEditar.png) | `/settings/channels/:id/edit` | Tela cheia, de baixo | M006 | Canais de venda |
| [Backup](telas/6-cadastros/Backup.png) | `/settings/backup` | Empilha na aba | M014 | Configurações, Backup · gerando |
| [Backup · gerando](telas/6-cadastros/BackupGerando.png) | `/settings/backup` | Folha inferior | M014 | Configurações, Backup |

## Acesso e estados

| Tela | Rota | Transição | Spec | Leva a |
| --- | --- | --- | --- | --- |
| [Abertura](telas/7-acesso-e-estados/Abertura.png) | `/` | Sem transição | M002 | Login |
| [Login](telas/7-acesso-e-estados/Login.png) | `/login` | Substitui tudo | M002 | Início |
| [Login · dados inválidos](telas/7-acesso-e-estados/LoginErro.png) | `/login` | Substitui tudo | M002 | Início |
| [Acesso encerrado](telas/7-acesso-e-estados/AcessoEncerrado.png) | `/login` | Substitui tudo | M002 | Início |
| [Trocar senha](telas/7-acesso-e-estados/TrocarSenha.png) | `/account/password` | Tela cheia, de baixo | M002 | Mais |
| [Primeiros passos](telas/7-acesso-e-estados/PrimeirosPassos.png) | `/` | Estado da mesma tela | M012 | Configurações, Formulário da impressora, Novo rolo, Nova simulação, Início · criar |
| [Lista · carregando](telas/7-acesso-e-estados/ListaCarregando.png) | qualquer lista | Estado da mesma tela | M003 | Comparar · escolher simulações, Nova simulação, Simulações · filtros, Listas · ordenação |
| [Lista · sem registros](telas/7-acesso-e-estados/ListaVazia.png) | qualquer lista | Estado da mesma tela | M003 | Comparar · escolher simulações, Nova simulação |
| [Lista · nada com esse filtro](telas/7-acesso-e-estados/ListaFiltroVazio.png) | qualquer lista | Estado da mesma tela | M003 | Comparar · escolher simulações, Nova simulação, Simulações · filtros, Listas · ordenação |
| [Lista · erro](telas/7-acesso-e-estados/ListaErro.png) | qualquer lista | Estado da mesma tela | M003 | Comparar · escolher simulações, Nova simulação |
| [Detalhe · carregando](telas/7-acesso-e-estados/DetalheCarregando.png) | qualquer detalhe | Estado da mesma tela | M003 | — |
| [Detalhe · erro](telas/7-acesso-e-estados/DetalheErro.png) | qualquer detalhe | Estado da mesma tela | M003 | Detalhe da venda |
| [Detalhe · registro excluído](telas/7-acesso-e-estados/DetalheInexistente.png) | qualquer detalhe | Estado da mesma tela | M003 | — |
| [Início · bloco com erro](telas/7-acesso-e-estados/InicioBlocoErro.png) | `/` | Estado da mesma tela | M012 | Detalhe da venda, Venda pendente, Venda cancelada, Detalhe da simulação, Detalhe · em análise, Backup, Início · criar |
| [Sem conexão](telas/7-acesso-e-estados/SemConexao.png) | qualquer tela | Estado da mesma tela | M003 | Registrar venda · produto, Vendas · filtros, Detalhe da venda, Venda pendente, Venda cancelada |
| [Falha ao salvar](telas/7-acesso-e-estados/FalhaSalvar.png) | qualquer tela | Estado da mesma tela | M003 | Sair sem salvar, Detalhe do rolo |
| [Venda enviada sem resposta](telas/7-acesso-e-estados/ResultadoDesconhecido.png) | `/sales/new` | Diálogo | M011 | Registrar venda · produto, Vendas · filtros, Detalhe da venda, Venda pendente, Venda cancelada, Registrar venda · dois itens |
| [Banco de dados fora do ar](telas/7-acesso-e-estados/BancoIndisponivel.png) | qualquer tela | Estado da mesma tela | M001 | Início |
| [Conflito de edição](telas/7-acesso-e-estados/Conflito.png) | qualquer formulário | Diálogo | M003 | Canais de venda, Formulário de canal |
| [Sair sem salvar](telas/7-acesso-e-estados/SairSemSalvar.png) | qualquer formulário | Diálogo | M003 | Novo produto · foto, Detalhe do produto, Novo produto, Lista de produtos |
| [Sair da venda](telas/7-acesso-e-estados/RascunhoVendaSair.png) | `/sales/new` | Diálogo | M011 | Início, Venda registrada, Registrar venda · dois itens |
| [Sair da simulação](telas/7-acesso-e-estados/RascunhoSair.png) | `/simulations/new` | Diálogo | M008 | Nova simulação · material, Comparar canais, Detalhe · em análise, Detalhe da simulação, Testar um preço, Energia, Formulário da impressora, Início, Nova simulação |
| [Retomar rascunho](telas/7-acesso-e-estados/RascunhoRetomar.png) | `/simulations` | Folha inferior | M008 | Comparar · escolher simulações, Nova simulação, Simulações · filtros, Listas · ordenação, Detalhe da simulação, Detalhe · em análise |
| [Sessão expirada](telas/7-acesso-e-estados/SessaoExpirada.png) | qualquer formulário | Folha inferior | M002 | Início, Login, Registrar venda · dois itens |
| [Confirmar exclusão](telas/7-acesso-e-estados/ExcluirConfirmar.png) | `/simulations/:id` | Diálogo | M009 | Detalhe · mais ações, Novo produto, Nova simulação, Atualizar parâmetros, Testar um preço, Comparar canais, Detalhe do produto, Detalhe da simulação |
| [Exclusão recusada · produto](telas/7-acesso-e-estados/ExcluirRecusado.png) | `/products/:id` | Diálogo | M010 | Produto · mais ações, Registrar venda · produto, Recalcular custo, Detalhe da simulação, Detalhe do produto |
| [Exclusão recusada · rolo](telas/7-acesso-e-estados/ExcluirRecusadoRolo.png) | `/materials/:id` | Diálogo | M005 | Materiais · rolos, Rolo · mais ações, Novo rolo, Usar como custo padrão, Detalhe do rolo |
| [Exclusão recusada · impressora](telas/7-acesso-e-estados/ExcluirRecusadoImpressora.png) | `/printers/:id` | Diálogo | M004 | Impressoras, Impressora · mais ações, Formulário da impressora, Detalhe da impressora |
| [Sair da conta](telas/7-acesso-e-estados/Sair.png) | `/more` | Diálogo | M002 | Relatórios · resumo e evolução, Materiais · rolos, Impressoras, Configurações, Trocar senha, Login |
| [É preciso atualizar o aplicativo](telas/7-acesso-e-estados/AtualizarApp.png) | `/simulations/:id/edit` | Estado da mesma tela | M007 | Detalhe da simulação |
| [Banco precisa ser atualizado](telas/7-acesso-e-estados/AtualizarBanco.png) | só a área afetada | Estado da mesma tela | M001 | Relatórios · resumo e evolução |
