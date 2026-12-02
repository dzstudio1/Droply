# DROPLY — ROADMAP OFICIAL

Atualizado em: 2026-12-02
Projeto: aplicativo multiplataforma para troca de arquivos
Plataformas: Windows x64, Linux x86_64 e Android ARM64
Arquitetura: Flutter + núcleo Rust

## Estado das fases

**Estado geral: PROJETO ENCERRADO — versão 1.0.0 de validação preparada em 02/12/2026.** As fases de desenvolvimento foram encerradas. A licença open source, a assinatura Android de produção, a matriz de testes físicos e a publicação pública não foram realizadas e ficam fora do escopo deste encerramento.

| Fase | Descrição | Status em 02/12/2026 |
|---|---|---|
| 00–05 | Fundação, arquitetura, UI, transferência local e protocolo | CONCLUÍDAS NO ESCOPO REGISTRADO |
| 06 | Descoberta de dispositivos | CONCLUÍDA NO CÓDIGO; teste físico pendente |
| 07 | Segurança e pareamento | CONCLUÍDA NO NÚCLEO E FLUXO SAS |
| 08 | Integração Flutter + Rust | CONCLUÍDA; bindings, UI e builds |
| 09 | Windows e ferramentas | IMPLEMENTADA; Release Windows compilado |
| 10 | Distribuição Linux | Pipeline existente; precisa recompilar com Fases 12–13 |
| 11 | Aplicativo Android | APK ARM64 compilado para validação; assinatura Debug |
| 12 | Comunicação e transferência | CONCLUÍDA — núcleo e integração Flutter |
| 13 | Segurança e dispositivos confiáveis | CONCLUÍDA — cofre nativo, autenticação e revogação |
| 14 | Otimização e UX | CONCLUÍDA NO ESCOPO 1.0.0 |
| 15 | Validação final | ENCERRADA — testes automatizados e smoke Windows aprovados; matriz física não executada |
| 16 | Publicação | ENCERRADA COMO RELEASE CANDIDATE 1.0.0; distribuição pública não realizada |

## Fases 06–16

### Fase 06 — Descoberta
UDP broadcast na porta 45821, anúncio simultâneo à escuta, IP de origem, deduplicação, filtragem do próprio aparelho e validação de pacotes. O teste automatizado usa loopback. Falta validar entre aparelhos físicos e redes com isolamento/firewall.

### Fase 07 — Segurança e pareamento
X25519, transcript vinculado aos dois aparelhos, HKDF-SHA256, SAS de seis dígitos, fingerprint SHA-256 e XChaCha20-Poly1305. A oferta de pareamento é transferida manualmente por copiar/colar.

### Fase 08 — Integração Flutter + Rust
Bindings Flutter Rust Bridge 2.13.0, serviço Dart tipado e tela de dispositivos. Chaves privadas e de sessão não são serializadas para Dart.

### Fase 09 — Windows
Interface e módulos utilitários Flutter; build Release Windows compilado. O pacote portátil ZIP está sendo preparado.

### Fase 10 — Linux
GitLab CI em Ubuntu 22.04 x86_64 gera DEB, AppImage e TAR.GZ, executando Cargo e Flutter tests/analyze. Os artefatos existentes são anteriores ao transporte protegido e precisam ser recompilados.

### Fase 11 — Android
Flutter e bridge compilam para ARM64. A pasta de recebimento usa armazenamento externo privado do aplicativo. O APK atual é assinado com Android Debug e não pode ser distribuído como versão oficial. Target SDK atual: 36.

### Fase 12 — Comunicação e transferência
- UDP 45821 para descoberta e TCP 45822 para transferência.
- Listener de recebimento e cliente de envio integrados às telas.
- Manifesto cifrado com nome, tamanho e SHA-256.
- Blocos de 256 KiB com XChaCha20-Poly1305 e nonce próprio por mensagem.
- Desafio aleatório por conexão vinculado ao AAD, IDs e sequência.
- SHA-256 validado antes de publicar o arquivo.
- Arquivo recebido em temporário e publicação sem sobrescrita.
- Limite de arquivo: 50 GiB; timeout de conexão 10 s e I/O 60 s.
- Máximo de duas sessões de recebimento simultâneas.

Limitações: a UI ainda não apresenta percentual, pausa, retomada ou cancelamento após iniciar; o histórico é volátil.

### Fase 13 — Segurança e dispositivos confiáveis
- ID estável guardado no cofre nativo do sistema.
- Pareamentos confirmados salvos no cofre nativo; restauração valida fingerprint da chave.
- Windows Credential Manager, Linux Secret Service compatível e backend Android nativo.
- Falha fechada quando o cofre está indisponível ou contém dados inválidos; sem fallback em texto puro.
- Confirmação/revogação persiste com rollback se o cofre falhar.
- Revogação remove e persiste a retirada da chave.
- TCP exige peer confiável e cifra manifesto, blocos e ACK.
- Desafio aleatório por conexão reduz replay de capturas antigas.

Limitação: Linux depende de Secret Service compatível (GNOME Keyring/KWallet) iniciado e desbloqueado.

### Fase 14 — Otimização e experiência
Transferência por streaming em blocos, limite de concorrência, timeouts, limite de tamanho, temporários exclusivos, prevenção de sobrescrita, SAF Android por stream, estados de carregamento/erro/conclusão, dispositivos confiáveis e telas de histórico/transferências implementados.

Limitações: sem progresso percentual/cancelamento/retomada, histórico volátil e perfilamento de dispositivos reais ainda necessário.

### Fase 15 — Validação
Validações automatizadas em 02/12/2026:
- Rust: 42 testes aprovados, 0 falhas.
- Flutter: 38 testes aprovados, 0 falhas.
- flutter analyze: sem problemas.
- Windows Release compilado.
- Android ARM64 Release compilado e assinatura conferida.
- Teste de rede automatizado com dois endpoints TCP locais.

Ainda pendente: transferências físicas Windows↔Android, Android↔Android, Windows↔Linux e Linux↔Android; firewalls, isolamento, VPN, interrupções, arquivos grandes; persistência do cofre após reinício/reinstalação; consumo e estabilidade prolongada.

Android: target SDK 36. Antes de elevar para Android 17/API 37, implementar ACCESS_LOCAL_NETWORK e solicitação em runtime conforme documentação oficial:
https://developer.android.com/privacy-and-security/local-network-permission

### Fase 16 — Publicação
README e guias técnicos atualizados, artefatos Android e Windows em preparação e pipeline Linux pronto para ser executado novamente. Publicação oficial bloqueada por:
1. licença não escolhida;
2. ausência de keystore Android de produção;
3. validação física multiplataforma pendente;
4. pipeline Linux a recompilar;
5. upload ao site ainda não executado.

GitLab deve permanecer privado. Não publicar o APK Debug.

## Testes e comandos de verificação

Rust:
- cargo fmt --all -- --check
- cargo test --workspace --locked

Flutter:
- cd apps/client
- flutter pub get --enforce-lockfile
- flutter analyze --no-pub
- flutter test --no-pub

Builds:
- flutter build windows --release
- flutter build apk --release --target-platform android-arm64

Linux: executar o pipeline .gitlab-ci.yml em runner Ubuntu 22.04; o job gera AppImage, DEB, TAR.GZ e SHA256SUMS.txt.

## Ações indispensáveis antes de encerrar a distribuição

1. Terminar builds Windows/Android com o código final e calcular checksums.
2. Enviar alterações ao GitLab privado e executar pipeline Linux atualizado.
3. Testar fluxo em aparelhos físicos e ambientes gráficos com keyring.
4. Escolher licença e adicioná-la ao repositório.
5. Configurar keystore Android de produção e gerar APK/AAB assinado.
6. Só então publicar pacotes no site e, se autorizado, tornar o repositório público.

Não há trabalho pendente de implementação básica de TCP/criptografia no escopo automatizado local. O que permanece é validação física e as decisões/infraestrutura necessárias para distribuição pública.
