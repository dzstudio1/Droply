# Compilação e desenvolvimento do Droply

Este guia descreve o ambiente e os comandos de referência. Builds de produção devem ser identificados por plataforma, arquitetura, commit e assinatura.

## Estrutura

- `Cargo.toml` / `Cargo.lock`: workspace Rust.
- `crates/`: núcleo, protocolo, descoberta, transferência, segurança e bridge.
- `apps/client/`: aplicativo Flutter.
- `apps/client/rust_builder/`: integração Flutter Rust Bridge.
- `scripts/linux/package-linux.sh`: empacotamento Linux.
- `.github/workflows/`: automação GitHub Actions.
- `.gitlab-ci.yml`: pipeline Linux legado/atual do GitLab.

## Ferramentas

- Rust stable + Cargo + rustfmt.
- Flutter 3.50.1 (versão usada nos pipelines registrados).
- Windows: Visual Studio Build Tools com C++ desktop.
- Linux: build-essential, clang, cmake, ninja-build, pkg-config, GTK 3, liblzma e libblkid.
- Android: Android SDK, platform-tools, Build Tools, NDK compatível com o Gradle do projeto e Java 17.

Não atualize Flutter, Rust, Gradle, NDK ou dependências de forma isolada sem executar a suíte e revisar compatibilidade.

## Preparar o ambiente

Na raiz do repositório:

```powershell
cargo --version
rustc --version
flutter --version
```

Baixe dependências Flutter com lockfile:

```powershell
Set-Location apps/client
flutter pub get --enforce-lockfile
Set-Location ../..
```

## Testes

```powershell
cargo fmt --all -- --check
cargo test --workspace --locked
```

```powershell
Set-Location apps/client
flutter analyze --no-pub
flutter test --no-pub
Set-Location ../..
```

A suíte Flutter e a suíte Rust não substituem testes de rede entre dispositivos independentes. Consulte os relatórios da Fase 12.

## Identidade visual

Os recursos de marca são mantidos em `assets/branding/`. Para atualizar os assets Flutter, os ícones Android e o ícone embutido no executável Windows:

```powershell
python -m pip install Pillow
python scripts/generate_brand_assets.py
```

O build Windows incorpora `apps/client/windows/runner/resources/app_icon.ico`. O Android usa os arquivos `mipmap-*/ic_launcher.png`. Os pacotes Linux recebem o PNG e o logotipo horizontal durante o empacotamento.

## Build Windows x64

Requer Windows e Visual Studio Build Tools com ferramentas C++ para desktop.

```powershell
Set-Location apps/client
flutter build windows --release
```

O bundle é gerado em `apps/client/build/windows/x64/runner/Release`. O executável depende das DLLs e da pasta `data`; distribua o bundle completo, não apenas o EXE.

## Build Linux x86_64

Em Ubuntu 22.04, instale as dependências usadas pelo pipeline:

```bash
sudo apt-get update
sudo apt-get install -y build-essential clang cmake ninja-build pkg-config libgtk-3-dev liblzma-dev libblkid-dev libstdc++-12-dev libfuse2 squashfs-tools desktop-file-utils patchelf zsync xvfb xauth
```

Com Flutter Linux habilitado:

```bash
cd apps/client
flutter pub get --enforce-lockfile
flutter build linux --release
cd ../..
bash scripts/linux/package-linux.sh
```

O script gera DEB, AppImage, TAR.GZ e SHA256SUMS.txt. Ele exige utilitários adicionais e executa smoke checks no ambiente Linux. Use runner Ubuntu 22.04 para reproduzir o pipeline.

## Build Android ARM64

Requer Android SDK/NDK e Java 17. Para validar a compilação:

```powershell
Set-Location apps/client
flutter build apk --debug --target-platform android-arm64
```

O APK Debug é apenas para desenvolvimento e não deve ser publicado.

Para APK Release assinado, configure as variáveis de ambiente de assinatura usadas por `apps/client/android/app/build.gradle.kts`:
- `DROPLY_RELEASE_STORE_FILE`
- `DROPLY_RELEASE_STORE_PASSWORD`
- `DROPLY_RELEASE_KEY_ALIAS`
- `DROPLY_RELEASE_KEY_PASSWORD`

Nunca armazene a keystore ou senhas no repositório. Em CI, use GitHub Actions Secrets e gere o arquivo da keystore em diretório temporário durante o job. Consulte o workflow Android e configure os secrets conforme a documentação do repositório.

## GitHub Actions

- `.github/workflows/ci.yml`: formatação/testes Rust e análise/testes Flutter em Windows e Ubuntu.
- `.github/workflows/release.yml`: builds Windows/Linux e criação de GitHub Release quando uma tag `v*` for enviada.
- O job Android do `.github/workflows/release.yml` é condicionado à variável `DROPLY_ANDROID_RELEASE_ENABLED=true` e aos secrets da keystore; quando habilitado, o APK assinado é anexado à mesma GitHub Release.

## Artefatos e reprodutibilidade

Registre para cada artefato:
- tag e commit de origem;
- plataforma e arquitetura;
- versão do Flutter/Rust/NDK;
- resultado de testes;
- assinatura (Android) e SHA-256.

Não reutilize pacotes de builds anteriores como se fossem resultados da execução atual.
