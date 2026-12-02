# Fase 12 — Comunicação e transferência multiplataforma

Data: 2026-12-02
Status: CONCLUÍDA — implementação e testes automatizados aprovados; validação física registrada como limitação do release 1.0.0

## Transporte

- Descoberta permanece em UDP broadcast na porta 45821.
- Transferência usa TCP na porta 45822.
- A tela Receber inicia e encerra o listener nativo.
- A tela Enviar lista apenas dispositivos encontrados e previamente pareados.
- O servidor valida o ID do destinatário e exige uma chave confiável para o remetente.
- O receptor limita a duas sessões simultâneas.

## Protocolo DPNT v1

1. O cliente abre TCP e envia magic, versão e IDs dos dois dispositivos.
2. O servidor consulta a chave do remetente no cofre nativo.
3. O servidor gera um desafio aleatório de 32 bytes e o envia cifrado.
4. Manifesto, blocos e confirmação ficam vinculados a esse desafio.
5. O manifesto contém nome, tamanho e SHA-256 do arquivo.
6. O conteúdo é transmitido em blocos de 256 KiB, cada um com nonce XChaCha20-Poly1305 próprio.
7. O receptor grava em arquivo temporário e calcula SHA-256 durante a gravação.
8. Só publica o arquivo após validar o hash; não substitui arquivos existentes.
9. O receptor envia confirmação autenticada e o remetente valida o hash confirmado.

AAD vincula tipo de mensagem, IDs do remetente/destinatário, sequência e desafio da conexão.

## Limites e proteções

- Tamanho máximo do arquivo: 50 GiB.
- Timeout de conexão: 10 segundos.
- Timeout de leitura/escrita: 60 segundos.
- Buffer de transferência limitado a 256 KiB por bloco.
- Nome de arquivo validado contra caminhos relativos, separadores, caracteres de controle e nomes inválidos.
- Arquivos recebidos usam diretório temporário exclusivo e publicação sem sobrescrita.
- O desafio por conexão impede reutilizar um fluxo antigo capturado como se fosse uma sessão nova.

## Integração Flutter

- Seleção de arquivo pelo File Picker.
- No Android, seleção SAF com cópia por stream para temporário quando o seletor fornece URI sem caminho local.
- Busca de dispositivos e envio via API Rust.
- Ativação/desativação do recebimento e seleção de destino.
- Histórico de transferências concluídas durante a sessão atual.
- Estado de carregamento e erro na interface.

## Testes

- Transferência TCP local entre cliente e servidor: aprovada.
- Autenticação do peer e recusa de dispositivo sem chave: aprovadas.
- Verificação SHA-256, nome inseguro e desafio por conexão: aprovados.
- A suíte completa Rust foi aprovada em 2026-12-02.

## Limitações restantes

- Ainda não há percentual de progresso por bloco, pausa, retomada ou cancelamento depois de iniciada a conexão.
- O histórico é mantido em memória durante a execução e não sobrevive ao encerramento do processo.
- A troca de ofertas de pareamento permanece por copiar/colar.
- Os testes usam sockets locais; falta transferir arquivos entre aparelhos físicos em Wi-Fi e entre plataformas diferentes.

Resultado: transporte TCP criptografado e autenticado implementado, ligado às telas Enviar/Receber e aprovado nos testes automatizados locais.