# Auditoria de dependências Rust — 2026-12-03

## Resultado

- Ferramenta: cargo-audit 0.23.0.
- Base de advisories: RustSec advisory database, 1.597 avisos carregados.
- Escopo: 234 dependências registradas em Cargo.lock.
- Código de saída: 0.
- Vulnerabilidades reportadas: nenhuma após a atualização criptográfica.
- Avisos informativos restantes: três pacotes sem manutenção isoladamente, todos associados ao backend Linux Secret Service selecionado pelo crate keyring 4.2.0.

## Correções aplicadas

- x25519-dalek atualizado de 2.0.1 para 3.0.0.
- curve25519-dalek atualizado de 4.1.3 para 5.1.0, versão corrigida para RUSTSEC-2026-0620.
- pin-project-lite atualizado de 0.2.18 (yanked) para 0.2.19.
- Testes Rust do workspace aprovados após a atualização: 42 testes, 0 falhas.
- cargo fmt --all -- --check aprovado.
- cargo clippy --workspace --all-targets --all-features -- -D warnings aprovado.

## Avisos informativos restantes

- RUSTSEC-2026-0370 — zvariant 5.15.1: projeto deixou de ser mantido como crate separado; suas APIs foram incorporadas ao zbus 6.
- RUSTSEC-2026-0371 — zbus_names 4.3.5: APIs incorporadas ao zbus 6.
- RUSTSEC-2026-0372 — zvariant_derive 5.15.1: pacote separado sem manutenção.

A árvore de dependências identifica o caminho atual como keyring 4.2.0 → zbus-secret-service-keyring-store 1.0.1 → zbus 5.19.0. Estes avisos são de manutenção, não vulnerabilidades de segurança, e não possuem versão corrigida disponível no advisory em 2026-12-03. Não foram adicionados ignores ao cargo-audit para ocultá-los.

## Limitações desta auditoria

cargo-audit verifica advisories conhecidos nas dependências Rust. Não substitui análise manual do código, análise dinâmica, testes de protocolo, varredura do binário por antivírus, testes de sistema operacional ou testes físicos de transferência. A auditoria não comprova ausência absoluta de vulnerabilidades desconhecidas.
