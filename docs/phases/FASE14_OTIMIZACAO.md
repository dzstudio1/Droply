# Fase 14 — Acabamento e otimização

Data: 2026-12-02
Status: CONCLUÍDA NO ESCOPO 1.0.0 — limitações de progresso/cancelamento/retomada documentadas

## Otimizações aplicadas

- Streaming em blocos de 256 KiB; o arquivo completo não é carregado na memória.
- Hash SHA-256 calculado durante a leitura e durante o recebimento.
- Arquivos recebidos primeiro em temporários exclusivos.
- Publicação final sem sobrescrever arquivos existentes.
- Limite explícito de tamanho de arquivo de 50 GiB.
- Duas sessões de recebimento simultâneas no máximo.
- Socket TCP com NODELAY e timeouts explícitos.
- Erros de conexão, validação, escrita e hash retornados à interface.
- Em Android, arquivos SAF sem caminho local são copiados por stream para temporário.
- A pasta Android padrão usa o diretório externo privado do aplicativo.
- Histórico, dispositivos confiáveis e estado do receptor aparecem nas telas correspondentes.

## UX implementada

- Seleção de arquivo, busca, lista de destinos confiáveis e botão Enviar.
- Escolha de pasta e ativação/desativação do listener na tela Receber.
- Indicadores de carregamento, falha e conclusão.
- Lista de dispositivos confiáveis com ação de revogação.
- Tela de transferências e histórico da sessão.

## Limitações de acabamento

- O envio apresenta estado de atividade, mas ainda não calcula percentual por bloco.
- Não há pausa, retomada ou cancelamento de transferências em andamento.
- Histórico e fila recente permanecem em memória durante a execução.
- O desempenho com arquivos de dezenas de GiB e múltiplos aparelhos precisa ser medido em dispositivos reais.
- O teste de interface não substitui revisão visual e acessibilidade em celulares, desktops e TVs.

Resultado: otimizações de memória, concorrência, I/O e fluxo de uso implementadas; perfilamento e refinamento físico seguem na Fase 15.