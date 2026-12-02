# Fase 10 — Distribuicao Linux (registro de execucao)

Data: 2026-12-02
Projeto: Droply
Alvo inicial: Linux x86_64 / Ubuntu 22.04
Plataforma de CI definida: GitLab CI/CD (alternativa ao GitHub Actions)

## Estado resumido

| Etapa | Estado | Evidencia |
|---|---|---|
| 10.1 Auditoria e preparacao | Concluida | Flutter, CMake Linux, Cargokit e workspace Rust inspecionados |
| 10.2 Preparacao Git | Parcialmente concluida | Repositorio local, filtros e commits criados; conta/projeto GitLab ainda precisam ser vinculados |
| 10.3 Ambiente Linux na nuvem | Preparado localmente | `.gitlab-ci.yml` configurado para Ubuntu 22.04; ainda nao executado |
| 10.4 Integracao Flutter + Rust | Corrigida localmente; falta validar no Linux | Caminhos FRB e Cargokit revisados; bundle exige libdroply_bridge.so |
| 10.5 Compilacao Release Linux | Pendente | Depende de runner GitLab |
| 10.6 TAR.GZ | Script preparado | Teste real depende do bundle Linux |
| 10.7 DEB | Script preparado | Teste real depende do runner Linux |
| 10.8 AppImage | Script preparado | Usa linuxdeploy e AppImage/appimagetool; teste real pendente |
| 10.9 Testes e compatibilidade | Pendente | Requer artefatos e ambiente Linux |
| 10.10 Release e documentacao | Parcial | Documentacao, checksums e artifacts configurados; publicacao pendente |

## Auditoria tecnica

- Aplicativo Flutter: `apps/client`.
- Alvo CMake Linux: `apps/client/linux`.
- Workspace Rust: `Cargo.toml` na raiz.
- FFI: `crates/droply-bridge` (crate-type cdylib/staticlib).
- Integracao Cargokit: `apps/client/rust_builder`.
- Identificador Linux: `com.droply.droply_app`.
- Executavel esperado: `droply_app`.
- Versao: `1.0.0+1`.
- SDK Flutter definido no pipeline: 3.50.1 stable, com SHA-256 verificado.

## Arquivos criados ou ajustados

- `.gitignore`: exclui builds, caches, artefatos locais, backups, diagnosticos e configuracoes locais.
- `.gitattributes`: finais de linha LF para arquivos multiplataforma.
- `.gitlab-ci.yml`: pipeline GitLab com Ubuntu 22.04, Flutter, Rust, testes, build e artifacts.
- `apps/client/flutter_rust_bridge.yaml`: caminho do crate Rust relativo e portavel.
- `apps/client/rust_builder/linux/CMakeLists.txt`: caminho do workspace Rust ajustado.
- `packaging/linux/droply.desktop`: entrada de menu Linux.
- `packaging/linux/README-LINUX.md`: instrucoes de instalacao e diagnostico.
- `scripts/linux/package-linux.sh`: geracao e validacao TAR.GZ, DEB e AppImage.

O script exige `libdroply_bridge.so`, verifica dependencias com `ldd`, valida o conteudo dos pacotes, instala/remove o DEB no runner descartavel, testa inicio grafico via Xvfb e gera SHA-256.

## Validacoes locais realizadas

- `cargo fmt --all -- --check`: aprovado.
- `cargo test --workspace --locked`: 29 testes aprovados.
- Sintaxe Bash do script: aprovada pelo Bash do Git for Windows.
- Caminhos FRB/Cargokit resolvem para `crates/droply-bridge`.
- `local.properties`, APK, builds, backups e diagnosticos ficaram fora do commit.

Avisos Rust: tres dependencias declaradas mas nao utilizadas; nao bloquearam os testes.

## Bloqueios restantes

1. A conta GitLab ainda precisa ser vinculada/autenticada para criar o projeto privado.
2. O repositorio local ainda nao foi enviado ao GitLab.
3. O pipeline GitLab ainda nao foi executado; nao ha build Linux comprovado.
4. Os arquivos AppImage, DEB e TAR.GZ ainda nao foram gerados nem testados.
5. A licenca do projeto continua pendente; manter o projeto privado ate essa decisao.

A Fase 10 so pode ser marcada como concluida apos pipeline verde, tres pacotes gerados, testes de instalacao/execucao e checksums conferidos.
