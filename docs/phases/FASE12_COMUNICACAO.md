# Fase 12 — Integração multiplataforma

## Protocolo

- Descoberta UDP: porta 45821.
- Transferência TCP: porta 45822.
- O protocolo de transferência da aplicação é DPNT.
- A integridade do arquivo é verificada com SHA-256 antes de disponibilizar o resultado.

## Evidência já existente

Foram feitos testes de conectividade UDP/TCP entre ambientes Windows, Android e Ubuntu/WSL. Eles verificam transporte de rede, mas **não equivalem a uma transferência real pelo aplicativo e pelo protocolo DPNT**.

Os testes unitários Rust, Flutter e a integração Flutter + Rust no Windows passaram no ambiente local. Isso confirma componentes e integração de código; não valida a matriz física.

## Matriz obrigatória

| Origem | Destino | Estado |
|---|---|---|
| Windows | Windows | Pendente |
| Windows | Linux | Pendente |
| Windows | Android | Pendente |
| Linux | Windows | Pendente |
| Linux | Linux | Pendente |
| Linux | Android | Pendente |
| Android | Windows | Pendente |
| Android | Linux | Pendente |
| Android | Android | Pendente |

## Roteiro de aprovação por combinação

1. Descobrir o outro dispositivo pela aplicação.
2. Parear e validar a identidade do dispositivo.
3. Transferir arquivos pequenos, médios e grandes usando DPNT.
4. Comparar o SHA-256 da origem e do destino.
5. Medir velocidade, memória e estabilidade.
6. Interromper a rede durante a transferência e verificar recuperação segura.
7. Repetir com versões compatíveis diferentes e registrar o resultado.

## Critério de conclusão

A fase só é aprovada quando as nove combinações tiverem evidências de transferência real, integridade e recuperação. Os testes de sockets isolados não substituem essa matriz.
