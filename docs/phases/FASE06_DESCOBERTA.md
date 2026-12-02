# Fase 06 — Descoberta de dispositivos

Data de encerramento da implementação: 2026-12-02
Status: CONCLUÍDA NO CÓDIGO E NOS TESTES AUTOMATIZADOS

## Entregas

- Descoberta UDP broadcast na porta 45821.
- O próprio dispositivo anuncia sua presença enquanto escuta anúncios de outros dispositivos.
- O anúncio contém identificador, nome e porta de serviço anunciada.
- O endereço IP do remetente é capturado junto com os metadados.
- Dispositivos repetidos são atualizados por identificador, sem duplicar a lista.
- O próprio dispositivo é filtrado pelo identificador local.
- Pacotes inválidos são ignorados; campos, versão, tamanho, UTF-8, ID, nome e porta são validados.
- A busca tem duração limitada, com máximo de 30 segundos.
- A tela Dispositivos passou a chamar a ponte Rust, mostrar dispositivos encontrados, endereço IP/porta, erros e estado de busca.

## Arquivos principais

- `crates/droply-discovery/src/lib.rs`
- `crates/droply-bridge/src/api/simple.rs`
- `apps/client/lib/services/droply_native_service.dart`
- `apps/client/lib/features/devices/devices_page.dart`

## Testes e evidências

- 8 testes da crate `droply-discovery` aprovados.
- Teste UDP local verifica o recebimento do anúncio e o IP de origem.
- Teste confirma que o ID do próprio dispositivo não aparece como par.
- Validação de dados malformados, magic, versão, tamanho e porta.
- A suíte completa Rust foi aprovada em 2026-12-02.

## Operação e limites

- Os aparelhos precisam estar na mesma rede local e a rede deve permitir UDP broadcast.
- Firewall pode exigir liberação de UDP 45821.
- Isolamento de clientes Wi-Fi pode impedir a descoberta.
- A porta 45822 é anunciada como porta de serviço do Droply; o servidor de transferência nessa porta pertence à Fase 12.
- Foi executado teste UDP automatizado local. Ainda não foi feito teste presencial entre dois aparelhos físicos; esse teste ficará na validação multiplataforma da Fase 15.

Resultado: descoberta ativa bidirecional implementada e ligada à tela Flutter. A Fase 06 está encerrada no escopo de descoberta; transporte de arquivos não faz parte desta fase.
