# Droply â€” Roadmap de conclusÃ£o

**VersÃ£o em preparaÃ§Ã£o:** 1.0.0-rc.1
**LicenÃ§a:** MIT OR Apache-2.0
**Plataformas-alvo:** Windows x64, Linux x86_64 e Android ARM64

A primeira publicaÃ§Ã£o serÃ¡ uma release candidate. A versÃ£o estÃ¡vel 1.0.0 sÃ³ deve ser declarada apÃ³s a matriz de transferÃªncias DPNT e a distribuiÃ§Ã£o Android assinada serem validadas.

## Estado por fase

| Fase | Estado | EvidÃªncia / pendÃªncia |
|---|---|---|
| 00â€“11 | ImplementaÃ§Ã£o-base | CÃ³digo e recursos principais implementados; artefatos antigos nÃ£o substituem os builds desta release. |
| 12 â€” IntegraÃ§Ã£o multiplataforma | Pendente | Executar as nove combinaÃ§Ãµes reais pelo aplicativo e protocolo DPNT. Testes isolados de sockets nÃ£o contam como aprovaÃ§Ã£o. |
| 13 â€” Testes e otimizaÃ§Ã£o | Parcialmente aprovada | Passaram: `cargo fmt --check`, Clippy com `-D warnings`, 42 testes Rust, `flutter analyze`, 38 testes Flutter e integraÃ§Ã£o Flutter + Rust no Windows. Ainda faltam transferÃªncia prolongada, falhas de rede, seguranÃ§a, memÃ³ria e bateria em dispositivos reais. |
| 14 â€” DistribuiÃ§Ã£o | Parcial | Build Release Windows e instalador Inno Setup produzidos. Linux depende da execuÃ§Ã£o do workflow em runner Ubuntu. Android de produÃ§Ã£o depende das credenciais da keystore existente. |
| 15 â€” GitHub | Em publicaÃ§Ã£o | LicenÃ§a dupla, README, changelog, contribuiÃ§Ã£o, seguranÃ§a, documentaÃ§Ã£o, Ã­cones e workflows preparados. RepositÃ³rio e primeira release dependem do push autorizado. |
| 16 â€” CI e releases | Configurado localmente | `ci.yml` testa Rust e Flutter em Windows/Ubuntu. `release.yml` constrÃ³i Windows/Linux e anexa APK quando os secrets Android forem habilitados. A aprovaÃ§Ã£o depende de executar os workflows no GitHub. |

## Fase 12 â€” Matriz DPNT obrigatÃ³ria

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

Cada cÃ©lula precisa validar descoberta, pareamento, transferÃªncia real DPNT, SHA-256, velocidade, estabilidade, desconexÃ£o/recuperaÃ§Ã£o e compatibilidade de versÃ£o.

## Fase 13 â€” PendÃªncias restantes

1. Testes de transferÃªncia longa e com arquivos grandes.
2. DesconexÃ£o, retomada e recuperaÃ§Ã£o de falhas.
3. RevisÃ£o de seguranÃ§a do protocolo e do armazenamento de identidades.
4. MediÃ§Ã£o de memÃ³ria, aquecimento e bateria em transferÃªncias reais.
5. Benchmark com pelo menos dois dispositivos Android confiÃ¡veis.

## Fase 14 â€” DistribuiÃ§Ã£o

- **Windows:** build Release e instalador Inno Setup com marca e licenÃ§as; confirmar a execuÃ§Ã£o final dos testes de instalaÃ§Ã£o, atualizaÃ§Ã£o e desinstalaÃ§Ã£o.
- **Linux:** gerar novamente DEB, AppImage e TAR.GZ a partir do commit da release; verificar Ã­cone, logotipo, licenÃ§as e SHA-256.
- **Android:** preservar a keystore `droply-upload-key.jks`; nÃ£o criar outra chave. O APK de produÃ§Ã£o sÃ³ pode ser gerado apÃ³s recuperar e validar senha, alias e senha da chave.

## Fase 15 â€” PublicaÃ§Ã£o

Incluir os arquivos de licenÃ§a `LICENSE-MIT` e `LICENSE-APACHE`; publicar cÃ³digo, documentaÃ§Ã£o, Ã­cones vetoriais e recursos de plataforma; manter keystore, credenciais, logs e builds locais fora do Git.

## Fase 16 â€” ManutenÃ§Ã£o

- CI em push e pull request.
- Releases iniciadas por tags `v*`.
- Checksums SHA-256 anexados a cada release.
- Android condicionado Ã  variÃ¡vel `DROPLY_ANDROID_RELEASE_ENABLED=true` e aos secrets de assinatura.
