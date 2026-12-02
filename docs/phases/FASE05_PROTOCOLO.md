# Fase 05 - Protocolo

Status: IMPLEMENTADA - VALIDACAO PENDENTE

## Implementado

- Assinatura binaria DPLY.
- Versao do protocolo.
- Identificacao de tipo de mensagem.
- Comprimento de payload.
- Limite maximo de payload.
- Codificacao de frames.
- Decodificacao de frames.
- Validacao de assinatura.
- Validacao de versao.
- Validacao de tipo.
- Validacao de comprimento.
- Codificacao e decodificacao de strings UTF-8.
- Testes unitarios.

## Tipos de mensagem

- Hello
- HelloAck
- TransferRequest
- TransferAccept
- TransferReject
- TransferChunk
- TransferComplete
- TransferCancel
- Error
- Ping
- Pong

## Limites

O protocolo define o formato das mensagens, mas ainda nao
implementa sockets, descoberta, autenticacao ou criptografia.

O transporte de rede sera integrado nas fases seguintes.
A seguranca criptografica sera tratada na Fase 07.

## Arquivos

crates/droply-protocol/src/lib.rs
