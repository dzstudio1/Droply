# DROPLY - ROADMAP

| Fase | Descricao | Status |
|---|---|---|
| 00 | Fundacao e ambiente | CONCLUIDA |
| 01 | Auditoria do codigo | CONCLUIDA |
| 02 | Arquitetura e reorganizacao | CONCLUIDA |
| 03 | Identidade visual e interface | CONCLUIDA |
| 04 | Nucleo de transferencia Rust | PREPARADA |
| 05 | Protocolo | PENDENTE |
| 06 | Descoberta de dispositivos | PENDENTE |
| 07 | Seguranca e privacidade | PENDENTE |
| 08 | Integracao interface-nucleo | VALIDADA PARCIALMENTE |
| 09 | Aplicativo Windows e modulos adicionais | CONCLUIDA NO WINDOWS |
| 10 | Preparacao e validacao Linux | BLOQUEADA - WSL 1 sem toolchain; dpkg/systemd com erro |
| 11 | Aplicativo Android | BUILD RELEASE VALIDADO - instalacao fisica pendente |
| 12 | Comunicacao multiplataforma e transferencia completa | PENDENTE - sem transporte TCP integrado |
| 13 | Seguranca e pareamento completo | PENDENTE |
| 14 | Otimizacao e experiencia final | PENDENTE |
| 15 | Testes de estabilidade e compatibilidade | PENDENTE |
| 16 | Documentacao e publicacao no GitHub | PENDENTE |

## Atualizacao de 01/12/2026

### Fase 09 - concluida no Windows

- 09.1: arquitetura Flutter modularizada em app, navegacao, widgets compartilhados e funcionalidades.
- 09.2: gerenciador de arquivos e tarefas; listagem, criacao, renomeacao, copia, movimentacao, exclusao, progresso e erros.
- 09.3: downloader HTTP/HTTPS com progresso, cancelamento, protecao contra sobrescrita e registro extensivel de conectores.
- 09.4: conversor de imagens por FFmpeg.
- 09.5: conversores de audio e video por FFmpeg.
- 09.6: conversor de documentos e planilhas por LibreOffice.
- 09.7: compactacao e extracao ZIP com limite de expansao e extracao segura.
- 09.8: integracao na interface em Ferramentas, acessivel pelo icone na barra superior; inclui arquivos, downloader, conversores, ZIP e tarefas.
- 09.9: validacao integrada Windows concluida.

### Evidencias da Fase 09

- flutter analyze: sem problemas.
- flutter test: 33 testes aprovados.
- flutter build windows --release: exit code 0.
- Smoke test do executavel: processo iniciou e permaneceu ativo por 5 segundos.
- Executavel: apps/client/build/windows/x64/runner/Release/droply_app.exe.
- Log final: diagnosticos/FASE09_9_WINDOWS_RELEASE_20261201.txt.
- Outros logs: FASE09_1_ARQUITETURA_20261201.txt, FASE09_2_FILE_TASKS_20261201.txt, FASE09_3_DOWNLOADER_20261201.txt, FASE09_4_09_5_CONVERSORES_20261201.txt, FASE09_6_OFFICE_CONVERTER_20261201.txt, FASE09_7_COMPRESSION_20261201.txt e FASE09_8_INTERFACE_20261201.txt.

### Dependencias e limites registrados

- FFmpeg e LibreOffice foram instalados no Windows para os conversores.
- O downloader possui registro de conectores extensivel; conectores especificos de provedores externos ainda nao foram cadastrados.
- A compactacao atual suporta ZIP.
- O seletor de pastas da interface aceita URI file:. O acesso a pastas Android por content URI/Storage Access Framework precisa ser adaptado na Fase 11.
- A ponte Flutter/Rust ainda precisa de validacao de runtime e transferencia real entre dispositivos; a Fase 08 permanece parcialmente validada.

### Fase 10 - Linux

- Ubuntu WSL 1 inicializa com o usuario daniel; OOBE concluido.
- A atualizacao do Ubuntu deixou 13 pacotes pendentes de configuracao.
- dpkg --configure -a falha na configuracao de systemd com "Cannot open '/etc/machine-id': Bad file descriptor".
- A instalacao de build-essential, clang, cmake, ninja-build, pkg-config, libgtk-3-dev e liblzma-dev foi bloqueada pelo erro de systemd.
- Rust/Cargo 1.100.1 e target x86_64-unknown-linux-gnu estao instalados; gcc, cmake, ninja e pkg-config continuam ausentes.
- Nenhuma compilacao Linux foi executada; fase bloqueada.
- Relatorio: docs/phases/FASE10_11_12_EXECUCAO_20261201.md.

### Fase 11 - Android

- Flutter 3.50.1, Dart 3.14.0, Java 17, Android SDK 36 e NDK 28.2.13676358.
- flutter doctor confirmou Android toolchain e licencas aceitas.
- flutter build apk --release --target-platform android-arm64 concluiu com exit code 0.
- APK: artifacts/android/Droply-1.0.0-arm64-release.apk (19.523.152 bytes).
- Application ID: com.droply.droply_app; minSdk 24; targetSdk 36.
- aapt confirmou metadados/permissoes e apksigner confirmou assinatura v2.
- A assinatura release ainda usa a chave debug; nao publicar este APK.
- ADB nao encontrou dispositivo conectado; instalacao e teste fisico pendentes.
- flutter analyze: sem problemas; flutter test: 33 aprovados; cargo test --workspace: 29 aprovados.

### Fase 12 - Comunicacao e transferencia

- Protocolo binario e descoberta UDP broadcast existem no nucleo.
- A ponte Flutter/Rust oferece descoberta que apenas escuta anuncios e copia local de arquivos.
- Nao existe transporte TCP/QUIC integrado nem fluxo funcional de envio/recebimento nas telas.
- Nao foi encontrado TcpListener/TcpStream no nucleo Rust; as telas Dispositivos, Enviar e Receber ainda exibem estados vazios.
- A transferencia local usa FNV-1a, que nao e hash criptografico.
- Fase pendente: implementar transporte, anuncio/descoberta bidirecional, integracao de UI e verificacoes de integridade; depois testar entre dois dispositivos reais na mesma rede.

A Fase 11 tem build ARM64 validado, mas ainda requer instalacao fisica e assinatura release propria. As Fases 10 e 12 permanecem bloqueadas/pendentes conforme as evidencias acima.
