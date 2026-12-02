# Fase 15 — Validação multiplataforma e estabilidade

Data: 2026-12-02
Status: ENCERRADA PARA O RELEASE CANDIDATE 1.0.0 — testes automatizados e smoke Windows aprovados; a matriz física não foi executada e permanece como limitação conhecida

## Validação automatizada local

- cargo fmt --all -- --check: aprovado.
- cargo test --workspace --locked: 42 testes Rust aprovados, 0 falhas.
- flutter analyze --no-pub: No issues found.
- flutter test --no-pub: 38 testes Flutter aprovados, 0 falhas.
- A suíte de rede testa TCP entre dois endpoints locais, autenticação, integridade, recusa de peer não confiável e AAD de desafio.
- A suíte de segurança testa X25519, HKDF, SAS, XChaCha20-Poly1305, corrupção e restauração/revogação do cofre.

## Builds executados em 02/12/2026

- Windows x64 Release: compilação aprovada após as últimas alterações.
- Windows ZIP: artifacts/windows/Droply-1.0.0-windows-x64.zip, 13.631.731 bytes; SHA-256 5DA641975C982E82308646C947121DE8186D2E02E806FBFC19728EBD07BA7972.
- Smoke Windows: droply_app.exe iniciado, permaneceu ativo por 5 segundos e encerrou sem erro.
- Android ARM64 Release: compilação aprovada após a atualização do manifesto.
- APK: artifacts/android/Droply-1.0.0-arm64-release.apk, 20.569.506 bytes; SHA-256 A694FA6EFFC021743FAA577E1CC2AE5BE13E6F15F6ECB611125DB4446B0F52B1.
- Application ID: com.droply.droply_app; versionName 1.0.0; target/compile SDK 36.
- Assinatura Android: certificado Debug; uso interno apenas.
- Linux: build pendente de nova execução pelo pipeline GitLab privado.

## Matriz física ainda necessária

1. Windows ↔ Android na mesma rede Wi-Fi.
2. Android ↔ Android em aparelhos separados.
3. Windows ↔ Linux.
4. Linux ↔ Android.
5. Redes com isolamento de clientes, firewall e VPN.
6. Arquivos pequenos, vazios e grandes.
7. Falha de conexão, encerramento do app, revogação e novo pareamento.
8. Persistência do cofre após reiniciar e reinstalar cada plataforma.

## Compatibilidade Android

A configuração atual usa target SDK 36. A documentação oficial do Android descreve a exigência de ACCESS_LOCAL_NETWORK para apps que visam Android 17/API 37 ou superior. Antes de elevar o target SDK para 37, será necessário declarar e solicitar a permissão em tempo de execução e lidar com negação/revogação. Não adicionar essa permissão enquanto o target continuar em 36.

Referência: https://developer.android.com/privacy-and-security/local-network-permission

## Resultado

As suítes automatizadas locais passaram e o smoke test básico do Windows foi aprovado. A conclusão física da Fase 15 exige aparelhos reais e redes independentes; não foi declarada sem esses testes.
