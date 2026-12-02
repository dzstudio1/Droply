# Fase 10 — Distribuição Linux

Data de conclusão: 2026-12-02  
Projeto: Droply  
Alvo validado: Linux x86_64 / Ubuntu 22.04  
CI/CD: GitLab CI/CD

## Estado final

| Etapa | Estado | Evidência |
|---|---|---|
| 10.1 Auditoria e preparação | Concluída | Flutter, CMake Linux, Cargokit, FFI e workspace Rust inspecionados |
| 10.2 Repositório e envio | Concluída | Projeto privado em https://gitlab.com/danieruuz25/Droply; branch main |
| 10.3 Ambiente Linux remoto | Concluída | Runner GitLab Ubuntu 22.04 x86_64; pipeline 3143416807 verde |
| 10.4 Integração Flutter + Rust | Concluída | Build incluiu libdroply_bridge.so no bundle e nos três pacotes |
| 10.5 Build Linux Release | Concluída | flutter build linux --release aprovado |
| 10.6 TAR.GZ | Concluída | Arquivo criado, 29 entradas conferidas e smoke test executado |
| 10.7 DEB | Concluída | Pacote gerado; metadados conferidos; instalação, inicialização e remoção no runner |
| 10.8 AppImage | Concluída | AppImage gerado, extração conferida e smoke test executado |
| 10.9 Testes e verificações | Concluída | Cargo, Flutter, ldd, conteúdo dos pacotes e SHA-256 aprovados |
| 10.10 Entrega e documentação | Concluída | Artefatos baixados para o PC e este relatório atualizado |

## Artefatos entregues

Diretório no PC: `E:\DROPLY\Droply\artifacts\linux\release`

| Arquivo | Tamanho |
|---|---:|
| `Droply-1.0.0-linux-x86_64.AppImage` | 20.158.968 bytes |
| `Droply-1.0.0-linux-x86_64.tar.gz` | 10.860.644 bytes |
| `droply-1.0.0_amd64.deb` | 8.885.514 bytes |
| `SHA256SUMS.txt` | 289 bytes |

Os três hashes foram comparados localmente com `SHA256SUMS.txt` e todos passaram:

- TAR.GZ: `283b7cc8a657eef90b705ce5836469acafbbd0aaa54a026e6db005fc82bfffe2`
- DEB: `0182162137db1a437727b6b036f6de1d8b438dcc6a5ce0273710e1a3470696a3`
- AppImage: `1a773bbc7abd016d54874a897fd165b2c5fbb4abf91d361ea297ad46b21603d1`

## Validações executadas

- `cargo fmt --all -- --check`: aprovado.
- `cargo test --workspace --locked`: aprovado.
- `flutter pub get --enforce-lockfile`: aprovado.
- `flutter analyze --no-pub`: aprovado.
- `flutter test --no-pub`: 33 testes aprovados.
- `flutter build linux --release`: aprovado.
- `ldd` no executável Flutter e na ponte Rust: sem dependências marcadas como `not found`.
- TAR.GZ: listagem e presença de `droply_app` e `libdroply_bridge.so` conferidas.
- DEB: metadados e conteúdo conferidos; instalação, inicialização gráfica e remoção executadas no runner descartável.
- AppImage: extração e presença de `AppRun` e da ponte Rust conferidas; inicialização gráfica executada.
- TAR.GZ, DEB e AppImage: smoke test de inicialização executado via Xvfb.
- Checksums: os três SHA-256 conferidos após o download no PC.

Os testes gráficos produziram avisos ATK/GSettings no ambiente headless do runner, mas os processos iniciaram e os smoke tests foram concluídos sem falha. Esses testes comprovam inicialização, não uma validação manual completa de todas as telas ou de transferências entre dispositivos.

## Pipeline e retenção

- Projeto: https://gitlab.com/danieruuz25/Droply
- Pipeline: https://gitlab.com/danieruuz25/Droply/-/pipelines/3143416807
- Job: https://gitlab.com/danieruuz25/Droply/-/jobs/18571604563
- Resultado do pipeline: success.
- Artefatos do CI: 10 arquivos enviados pelo GitLab; retenção configurada para 30 dias.

## Escopo e observações

- Os pacotes produzidos são para Linux x86_64 (amd64), com Ubuntu 22.04 como ambiente de build. A instalação em outras distribuições depende das bibliotecas de sistema disponíveis, conforme descrito em `packaging/linux/README-LINUX.md`.
- O teste de inicialização gráfica foi automatizado e executado em Xvfb; não substitui teste de uso real em uma estação Linux.
- O projeto permanece privado porque a decisão/licença de distribuição ainda está pendente. Nenhum lançamento público foi criado.
- Esta fase entrega os pacotes Linux compilados. Ela não declara que todas as funcionalidades de produto ou transferências de ponta a ponta estejam validadas.

**Resultado:** Fase 10 concluída para a geração, verificação e entrega dos pacotes Linux x86_64.
