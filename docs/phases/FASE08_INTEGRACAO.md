# Fase 08 — Integração Flutter + Rust

Data de encerramento da implementação: 2026-12-02
Status: CONCLUÍDA — CONTRATO, BINDINGS, INTERFACE, TESTES E BUILDS WINDOWS/ANDROID

## Entregas

- API Rust centralizada em `crates/droply-bridge/src/api/simple.rs`.
- Bindings Dart e dispatcher Rust regenerados com flutter_rust_bridge 2.13.0.
- `DroplyNativeService` expõe modelos tipados para descoberta e pareamento.
- A inicialização do `RustLib` é aguardada antes da abertura do aplicativo; falhas de inicialização têm tela específica e opção de tentar novamente.
- A interface de Dispositivos chama a descoberta nativa, apresenta lista, IP, porta, IDs e falhas.
- Fluxo de pareamento na interface: oferta local, copiar, colar oferta do par, verificar ID, comparar SAS e confirmar.
- A listagem de dispositivos vinculados mostra metadados e fingerprint.
- Chaves privadas e chaves de sessão permanecem no núcleo Rust; não são serializadas pelas bindings para Dart.
- A função antiga que devolvia segredo aleatório diretamente ao Dart foi removida da API, do serviço e das bindings.
- Dependência `collection` declarada diretamente no `pubspec.yaml`, conforme import do código gerado.

## Arquivos principais

- `crates/droply-bridge/src/api/simple.rs`
- `crates/droply-bridge/src/frb_generated.rs`
- `apps/client/lib/src/rust/api/simple.dart`
- `apps/client/lib/src/rust/frb_generated.dart`
- `apps/client/lib/services/droply_native_service.dart`
- `apps/client/lib/features/devices/devices_page.dart`
- `apps/client/test/droply_native_service_test.dart`
- `apps/client/integration_test/simple_test.dart`
- `apps/client/pubspec.yaml`
- `apps/client/pubspec.lock`

## Validações executadas em 2026-12-02

- flutter_rust_bridge_codegen 2.13.0: geração concluída.
- `cargo fmt --all`: aprovado.
- `cargo test --workspace --locked`: aprovado; 37 testes Rust, 0 falhas.
- `dart format`: arquivos Dart alterados formatados.
- `flutter analyze --no-pub`: No issues found.
- `flutter test --no-pub`: 38 testes aprovados.
- `flutter build windows --release`: aprovado; executável gerado em `apps/client/build/windows/x64/runner/Release/droply_app.exe`.
- `flutter build apk --release --target-platform android-arm64`: aprovado; a ponte Rust foi compilada para `aarch64-linux-android`.

## Artefato Android recompilado

- Caminho interno: `artifacts/android/Droply-1.0.0-arm64-release.apk`
- Application ID: `com.droply.droply_app`
- Tamanho: 19.818.604 bytes.
- SHA-256: `341A1036ECC039EB4B344886B4560E27C31606C8233628730CACB44D334B6723`.
- Assinatura conferida por apksigner: certificado Android Debug. O arquivo é para validação interna e não deve ser publicado.

## Limites explícitos

- A tela de descoberta e pareamento está integrada ao núcleo; envio/recebimento real ainda depende da Fase 12.
- A troca das ofertas de pareamento é manual por copiar/colar nesta etapa.
- O ID do dispositivo é gerado para a execução atual; identidade estável e persistência de dispositivos confiáveis entram na Fase 13.
- O teste UDP automatizado usa loopback. Ainda falta validar a descoberta e o pareamento presencialmente entre dispositivos físicos na mesma rede.
- A compilação Linux deve ser atualizada após estas mudanças; a validação final de todas as plataformas fica na Fase 15.

Resultado: contratos Rust/Dart, bindings, inicialização, tela de descoberta/pareamento e builds Windows/Android integrados e aprovados. Transferência pela rede e teste físico continuam nas fases seguintes.
