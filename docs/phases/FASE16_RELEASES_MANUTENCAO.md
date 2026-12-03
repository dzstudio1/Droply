# Fase 16 — CI, releases e manutenção

## CI

`.github/workflows/ci.yml` executa em push e pull request:
- Rust: formatação, Clippy com warnings tratados como erro e testes do workspace.
- Flutter: resolução bloqueada de dependências, análise estática e testes.
- Windows: integração Flutter + Rust no runner Windows.

## Release multiplataforma

`.github/workflows/release.yml` é acionado por tags `v*` ou manualmente com uma tag existente.

- Windows x64: bundle portátil ZIP, instalador Inno Setup EXE, teste de instalação, abertura, atualização e desinstalação.
- Linux x86_64: DEB, AppImage e TAR.GZ, smoke tests e verificação dos recursos de marca.
- Checksums: SHA-256 por plataforma e manifesto combinado.
- GitHub Release: publicação dos artefatos gerados para a tag.

## Android

O job Android está no próprio workflow de release e é opcional até a assinatura ser configurada.

Variável do repositório:
- `DROPLY_ANDROID_RELEASE_ENABLED=true`

Secrets obrigatórios:
- `DROPLY_ANDROID_KEYSTORE_BASE64`
- `DROPLY_ANDROID_KEYSTORE_PASSWORD`
- `DROPLY_ANDROID_KEY_ALIAS` — alias existente: `droply-upload`
- `DROPLY_ANDROID_KEY_PASSWORD`

O job cria um keystore temporário a partir do secret, compila APK ARM64 Release, verifica a assinatura e anexa o APK à mesma release. O arquivo JKS original não deve ser enviado ao Git nem substituído.

## Critério de conclusão

A Fase 16 só é aprovada quando o CI tiver passado no GitHub e uma tag de release tiver produzido e publicado os artefatos esperados. O APK só faz parte da release quando a variável e os quatro secrets Android estiverem configurados.
