# Fase 10 — Distribuicao Linux (registro de execucao)

Data: 2026-12-02
Projeto: Droply
Alvo inicial: Linux x86_64 / Ubuntu 22.04

## Estado resumido

| Etapa | Estado | Evidencia |
|---|---|---|
| 10.1 Auditoria e preparacao | Concluida | Flutter, CMake Linux, Cargokit e workspace Rust inspecionados |
| 10.2 Preparacao GitHub | Parcial | Git local criado, filtros e commits feitos; autenticacao CLI e repositorio remoto pendentes |
| 10.3 Ambiente Linux na nuvem | Preparado localmente | Workflow GitHub Actions criado; ainda nao executado |
| 10.4 Integracao Flutter + Rust | Corrigida localmente; falta validar no Linux | Caminhos do FRB e Cargokit normalizados e revisados |
| 10.5 Compilacao Release Linux | Pendente | Depende da execucao do workflow |
| 10.6 TAR.GZ | Script preparado | Teste real depende do bundle Linux |
| 10.7 DEB | Script preparado | Instalacao e teste real dependem do runner Linux |
| 10.8 AppImage | Script preparado | Usa linuxdeploy e AppImage/appimagetool; teste real pendente |
| 10.9 Testes e compatibilidade | Pendente | Requer os artefatos e ambiente Linux |
| 10.10 Release e documentacao | Parcial | Documentacao, workflow e checksums preparados; publicacao pendente |

## Auditoria tecnica

- Aplicativo Flutter: `apps/client`.
- Alvo CMake Linux: `apps/client/linux`.
- Workspace Rust: `Cargo.toml` na raiz.
- FFI: `crates/droply-bridge`.
- Integracao Cargokit: `apps/client/rust_builder`.
- Identificador Linux: `com.droply.droply_app`.
- Executavel esperado: `droply_app`.
- Versao lida de `pubspec.yaml`: `1.0.0+1`.
- Icone de origem: icone Android `mipmap-xxxhdpi`, 192x192.

## Arquivos criados ou ajustados

- `.gitignore`: exclusao de builds, caches, artefatos locais, backups, diagnosticos e configuracoes locais.
- `.gitattributes`: finais de linha LF para scripts e arquivos de configuracao multiplataforma.
- `.github/workflows/linux-release.yml`: workflow Ubuntu 22.04 para testes, build e empacotamento.
- `apps/client/flutter_rust_bridge.yaml`: caminho do crate Rust em formato relativo portavel.
- `apps/client/rust_builder/linux/CMakeLists.txt`: caminho relativo do workspace Rust ajustado.
- `packaging/linux/droply.desktop`: entrada de menu Linux.
- `packaging/linux/README-LINUX.md`: instrucoes iniciais de instalacao e diagnostico.
- `scripts/linux/package-linux.sh`: geracao e verificacao de TAR.GZ, DEB e AppImage.

O script de empacotamento exige `libdroply_bridge.so`, verifica dependencias com `ldd`, valida os conteudos dos pacotes e realiza smoke tests graficos via Xvfb no runner.

## Validacoes locais realizadas

- `cargo fmt --all -- --check`: aprovado.
- `cargo test --workspace --locked`: 29 testes aprovados; testes de documentacao sem falhas.
- Sintaxe Bash do script de empacotamento: aprovada pelo Bash do Git for Windows.
- Caminhos do Cargokit e do FRB: ambos resolvem para `crates/droply-bridge`.
- Arquivos locais `local.properties`, APK, builds, backups e diagnosticos ficaram fora do commit.

Avisos Rust observados: tres dependencias declaradas mas nao utilizadas (duas referencias a `droply-core` e uma a `droply-protocol`). Nao bloquearam os testes.

## Bloqueios e criterios de conclusao

1. A autenticacao do GitHub CLI via device flow ainda precisa ser autorizada pelo proprietario da conta.
2. O repositorio remoto privado `dzstudio1/Droply` ainda nao foi criado nem recebeu o push.
3. O workflow ainda nao foi executado; portanto nao existe comprovacao de compilacao Linux.
4. Nenhum dos tres pacotes foi gerado ou testado em Linux ate este registro.
5. A licenca do projeto continua pendente; manter o repositorio privado ate definir a licenca e revisar a publicacao.

A Fase 10 nao deve ser marcada como concluida antes do build Linux, dos tres pacotes, dos smoke tests e da verificacao dos checksums.
