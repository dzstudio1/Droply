# Droply — Arquitetura inicial

## Objetivo
Aplicativo de transferência de arquivos entre Android, Windows e Linux.

## Workspace Rust
- `droply-core`: tipos compartilhados e modelos básicos.
- `droply-protocol`: mensagens de controle.
- `droply-discovery`: registro de dispositivos descobertos.
- `droply-transfer`: estado e progresso de transferências.
- `droply-security`: tipos iniciais de política de segurança.

## Aplicações
- `apps/windows`: interface e integração Windows.
- `apps/linux`: interface e integração Linux.
- `apps/android`: interface e integração Android.

## Limites desta fase
Esta fase estabelece a arquitetura compilável e testável. Ainda não implementa
descoberta real na rede, transporte de arquivos, criptografia, interfaces gráficas
ou pacotes instaláveis.
