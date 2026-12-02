# Droply

**Droply** é um aplicativo multiplataforma para enviar e receber arquivos entre dispositivos próximos, com interface Flutter e núcleo nativo em Rust.

Plataformas de destino: Windows x64, Linux x86_64 e Android ARM64.

## Recursos implementados

- Descoberta de dispositivos na mesma rede local por UDP broadcast.
- Pareamento entre dispositivos por troca de ofertas, acordo de chaves X25519 e comparação de um código SAS de seis dígitos.
- Identidade persistente do aparelho.
- Lista de dispositivos confiáveis, armazenamento de chaves no cofre nativo do sistema e revogação.
- Transferência TCP de arquivos entre dispositivos previamente pareados.
- Manifesto e blocos criptografados com XChaCha20-Poly1305.
- Desafio aleatório por conexão, vinculação de sequência e metadados por AAD, para rejeitar replay de uma sessão capturada.
- Verificação SHA-256 de ponta a ponta antes de publicar o arquivo recebido.
- Arquivos recebidos são escritos em temporário, não sobrescrevem arquivos existentes e só são publicados após a verificação.
- Seleção de arquivos e pastas, telas de envio, recebimento, transferências e histórico.

## Requisitos de rede

- Os aparelhos precisam estar conectados à mesma LAN/Wi-Fi ou a redes que possuam rota entre si.
- UDP **45821**: descoberta e anúncios.
- TCP **45822**: transferência de arquivos.
- O firewall de cada sistema precisa permitir o tráfego correspondente.
- Redes Wi-Fi com isolamento de clientes, VPNs e redes de convidados podem impedir a descoberta ou a conexão.

## Como usar

1. Instale o Droply nos dois dispositivos.
2. Conecte ambos à mesma rede local.
3. Abra **Dispositivos** em cada aparelho e troque as ofertas de pareamento usando os botões **Copiar oferta** e o campo para colar a oferta recebida.
4. Compare o mesmo código de seis dígitos nos dois aparelhos e confirme o vínculo em ambos.
5. No dispositivo que receberá o arquivo, abra **Receber**, selecione a pasta (Windows/Linux) e ative o recebimento.
6. No dispositivo remetente, abra **Enviar**, selecione o arquivo, atualize a busca e envie para o dispositivo confiável.

O pareamento é feito manualmente por copiar/colar nesta versão. A chave privada e as chaves de sessão permanecem no núcleo Rust e no armazenamento seguro nativo.

## Onde os arquivos recebidos são salvos

- **Windows/Linux:** na pasta escolhida pelo usuário na tela Receber.
- **Android:** em \`Android/data/com.droply.droply_app/files/Droply/Received\`, no armazenamento externo privado do aplicativo. O acesso e a visibilidade dessa pasta dependem do gerenciador de arquivos e da versão do Android.

## Segurança e limites conhecidos

- A chave de sessão é estabelecida por X25519 e derivada com HKDF-SHA256.
- O código SAS evita confirmar um pareamento sem comparar a identidade dos dois lados.
- O armazenamento persistente usa o cofre seguro nativo: Windows Credential Manager, Secret Service compatível no Linux e o backend nativo Android.
- No Linux, o ambiente gráfico precisa fornecer um serviço Secret Service compatível e desbloqueado. O Droply falha de forma explícita se o cofre não estiver disponível; não grava as chaves em texto puro como fallback.
- O histórico mostrado no aplicativo permanece em memória durante a execução atual.
- A interface mostra estado de envio, mas ainda não oferece percentual de progresso, pausa, retomada ou cancelamento de um arquivo que já começou.
- O teste automatizado de rede usa sockets locais. Ainda são necessários testes físicos entre aparelhos em Wi-Fi, redes diferentes, firewalls e arquivos grandes.
- O APK gerado pelo ambiente de desenvolvimento usa a assinatura Android Debug e **não deve ser distribuído como versão oficial**.
- O repositório permanece privado até a licença ser escolhida e adicionada.

## Compilação e testes

O workspace Rust está na raiz e o aplicativo Flutter em \`apps/client\`.

### Rust

\`\`\`powershell
cargo fmt --all -- --check
cargo test --workspace --locked
\`\`\`

### Flutter

\`\`\`powershell
cd apps/client
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub
\`\`\`

### Builds

\`\`\`powershell
flutter build windows --release
flutter build apk --release --target-platform android-arm64
\`\`\`

Para Linux, o pipeline GitLab usa runner Ubuntu 22.04 x86_64, executa as verificações e gera AppImage, DEB e TAR.GZ. Consulte \`.gitlab-ci.yml\` e \`packaging/linux/README-LINUX.md\`.

## Diretórios de artefatos

- \`artifacts/windows/\`: pacote portátil Windows x64.
- \`artifacts/android/\`: APK ARM64 para validação interna.
- \`artifacts/linux/release/\`: DEB, AppImage, TAR.GZ e checksums gerados pelo pipeline Linux.

## Encerramento do projeto — versão 1.0.0

O desenvolvimento do Droply foi encerrado em 2026-12-02. O núcleo de transferência, pareamento, proteção, integração Flutter e builds de validação foram concluídos no escopo registrado. Foram aprovados 42 testes Rust, 38 testes Flutter, análise estática Flutter e smoke test básico do Windows.

Os arquivos Windows e Android estão em artifacts/. O ZIP Windows contém todos os binários e recursos necessários; o EXE separado depende desses arquivos. O APK ARM64 está assinado com Android Debug e serve somente para instalação e validação interna.

Este encerramento não declara uma publicação pública: a licença open source não foi escolhida, a keystore Android de produção não foi configurada, os testes físicos entre aparelhos não foram executados e o pipeline Linux precisa ser executado novamente. O repositório permanece privado. Essas limitações ficam documentadas e não impedem considerar encerrado o ciclo atual de desenvolvimento.

## Documentação

- \`docs/phases/ROADMAP.md\`
- \`docs/phases/FASE12_COMUNICACAO.md\`
- \`docs/phases/FASE13_SEGURANCA.md\`
- \`docs/phases/FASE14_OTIMIZACAO.md\`
- \`docs/phases/FASE15_VALIDACAO.md\`
- \`docs/phases/FASE16_PUBLICACAO.md\`
