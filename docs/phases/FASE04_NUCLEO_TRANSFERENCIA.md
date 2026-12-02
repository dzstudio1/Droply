# Fase 04 - Nucleo de Transferencia em Rust

Status: IMPLEMENTADA - VALIDACAO PENDENTE

## Implementado

- Transferencia local de arquivos reais.
- Leitura e escrita em blocos.
- Tamanho de bloco configuravel.
- Limite de tamanho de bloco.
- Relatorio de progresso.
- Cancelamento por sinal atomico.
- Protecao contra sobrescrita por padrao.
- Sobrescrita somente quando autorizada.
- Escrita em arquivo temporario.
- Sincronizacao do arquivo antes da publicacao.
- Verificacao de integridade apos a escrita.
- Tratamento de erros de entrada e saida.
- Testes unitarios.

## Integridade

A implementacao inicial usa FNV-1a de 64 bits.
Essa funcao serve para detectar alteracoes acidentais,
mas nao oferece protecao criptografica contra adulteracao.

SHA-256, autenticacao e criptografia ficam para a Fase 07.

## Limites

Esta fase implementa transferencia local de arquivos.
Ainda nao existe transferencia entre dispositivos pela rede.
A integracao com o protocolo e descoberta sera realizada
nas fases correspondentes.

## Arquivos

crates/droply-transfer/src/lib.rs
