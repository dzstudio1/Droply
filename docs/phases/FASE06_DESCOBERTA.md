# Fase 06 - Descoberta de dispositivos

## Implementado
- Descoberta por UDP broadcast na rede local.
- Anuncio de dispositivos.
- Recebimento de anuncios.
- Identificador, nome e porta de transferencia.
- Validacao de magic, versao, tamanho e UTF-8.
- Remocao de dispositivos duplicados durante uma busca.
- Testes automatizados do protocolo de descoberta.

## Porta padrao
UDP 45821.

## Observacoes
Os dispositivos precisam estar na mesma rede local e com broadcast permitido.
O firewall pode precisar liberar UDP 45821.
Redes Wi-Fi com isolamento de clientes podem bloquear a descoberta.

A descoberta anuncia metadados publicos. Ela nao autentica dispositivos.
