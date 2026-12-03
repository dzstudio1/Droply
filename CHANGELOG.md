# Changelog

As mudanças relevantes do Droply serão registradas neste arquivo.

O formato segue as convenções de Keep a Changelog e versionamento semântico.

## [Unreleased]

### Added
- Preparação de documentação para contribuição e compilação.
- Workflows GitHub Actions para testes automatizados e releases Windows/Linux.
- Configuração Dependabot para revisar dependências Cargo, pub e GitHub Actions.

### Changed
- Atualização de x25519-dalek para 3.0.0 e curve25519-dalek para 5.1.0, corrigindo o advisory RUSTSEC-2026-0620.
- pin-project-lite atualizado para 0.2.19, removendo a referência à versão yanked do lockfile.
- Auditoria cargo-audit adicionada ao GitHub Actions; três avisos informativos de crates Linux sem manutenção estão documentados em docs/security/CARGO_AUDIT.md.
- Licenciamento duplo MIT OR Apache-2.0 incluído no workspace Rust.
- Identidade visual Droply aplicada aos recursos de inicialização Android e ao recurso de ícone do executável Windows.
- Logotipo e ícone incluídos como assets do aplicativo Flutter e como recursos de pacotes Linux.

## [1.0.0] - Release candidate

### Added
- Interface Flutter para Windows, Linux e Android.
- Núcleo Rust para descoberta, pareamento, segurança e transferência.
- Descoberta de dispositivos via UDP.
- Pareamento X25519 com confirmação SAS.
- Cofre de dispositivos confiáveis.
- Transferência TCP autenticada e criptografada.
- Verificação de integridade SHA-256.
- Pacotes Linux DEB, AppImage e TAR.GZ no pipeline GitLab.
- Build Windows e APK Android para validação.

### Known limitations
- Matriz física de nove combinações ainda não concluída.
- Sem pausa, retomada ou cancelamento de transferências em andamento.
- Histórico não persistente.
- Requer Secret Service compatível no Linux.
- O APK Debug é apenas para testes e não pode ser distribuído.
