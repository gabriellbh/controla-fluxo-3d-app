# M014 — Backup

**Depende de:** M003. **Web:** 014, ainda em validação: planejar esta spec só depois que ela for arquivada. **Decisões:** DM11.

## Objetivo

Lembrar do backup e permitir gerá-lo pelo celular, no mesmo formato do web.

## Escopo

**Inclui:** situação do último backup, lembrete e exportação.

**Não inclui:** importação. Ela apaga e substitui os dados de todos os usuários; fica no web, onde é possível conferir o arquivo com calma. A tela explica isso.

## Regras do web que valem

RN-014-01, RN-014-05, RN-014-13, RN-014-14 e RN-014-19, e RF-014-01 a RF-014-04.

## Requisitos funcionais

- **RF-M014-01** — Em Configurações → Backup, mostrar data e autor da última exportação e o que o arquivo contém e não contém.
- **RF-M014-02** — Antes de exportar, avisar que o arquivo tem dados comerciais e nomes de usuários, não é criptografado e não inclui fotos.
- **RF-M014-03** — Exportar com andamento e opção de cancelar e abrir o compartilhamento do sistema.
- **RF-M014-04** — No Início, lembrar a partir de 7 dias sem exportação.

## Regras

- **RN-M014-01** — Sequência: `begin_backup_export`, `read_backup_part` para cada parte, conferência das contagens, integridade, gravação local e `finish_backup_export`. Falha ou cancelamento chama `discard_backup`.
- **RN-M014-02** — O arquivo segue o formato do web (`src/features/backup/domain/envelope.ts`): ordem das chaves, versão e SHA-256 sobre o texto canônico. Números de registro continuam texto.
- **RN-M014-03** — A exportação só é registrada quando o arquivo está completo no aparelho **e** a pessoa conclui o compartilhamento, se o sistema informar o resultado. Fechar sem enviar não conta.
- **RN-M014-04** — O arquivo é apagado do aplicativo depois do compartilhamento e na abertura seguinte.
- **RN-M014-05** — A tela permanece ligada durante a exportação. Ir para o segundo plano pode interrompê-la, e a tela avisa antes.
- **RN-M014-06** — Exportar até 50 MB não pode esgotar a memória do aparelho.

## Critérios de aceite

- **CA-M014-01** — O web importa um arquivo gerado no aplicativo e chega aos mesmos totais (PM6).
- **CA-M014-02** — Com os mesmos dados, o conteúdo de `data` e `counts` é igual ao do web.
- **CA-M014-03** — Cancelar no meio não registra a exportação nem deixa arquivo no aparelho.
- **CA-M014-04** — Exportar no celular zera o lembrete também no web.
- **CA-M014-05** — Mais de 1.000 vendas são exportadas por completo.

## Pontos a confirmar

Nenhum.
