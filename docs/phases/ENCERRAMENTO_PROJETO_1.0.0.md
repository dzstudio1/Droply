# Encerramento do projeto Droply — versão 1.0.0

Data: 02/12/2026
Estado: PROJETO ENCERRADO — RELEASE CANDIDATE DE VALIDAÇÃO

## Entregas

- Aplicativo Flutter integrado ao núcleo Rust.
- Descoberta UDP na porta 45821.
- Pareamento X25519/SAS e gestão de dispositivos confiáveis.
- Transferência TCP criptografada na porta 45822.
- Blocos autenticados, desafio por conexão e verificação SHA-256.
- Recebimento por arquivo temporário e sem sobrescrita.
- Cofre nativo para identidade e chaves de pareamento.
- Telas Enviar, Receber, Dispositivos, Transferências e Histórico.
- Build Windows x64.
- APK Android ARM64 de validação.
- Pipeline Linux documentado para DEB, AppImage e TAR.GZ.
- Documentação técnica e roadmap atualizados.

## Verificação final

- 42 testes Rust: aprovados.
- 38 testes Flutter: aprovados.
- Flutter Analyze: sem problemas.
- Windows Release: compilado.
- Windows smoke test: processo iniciou, permaneceu ativo por cinco segundos e encerrou sem erro.
- Android ARM64: APK compilado; application ID conferido.
- Git commit local: 5311606 Implement secure peer-to-peer transfer and release preparation.
- Árvore Git estava limpa após esse commit; os arquivos de release são ignorados pelo Git.

## Arquivos de entrega

Windows:
- artifacts/windows/Droply-1.0.0-windows-x64.exe
- artifacts/windows/Droply-1.0.0-windows-x64.zip — pacote recomendado, contém DLLs e pasta de recursos.
- EXE SHA-256: F958491CC72C875CE20BB6C8C56A583BD62E809373ED2A06F231272EF8EE445C
- ZIP SHA-256: 8966DF80AB475FA90D58C9F37083387B765B931B0A8D682F2B157C77225B3AED
- Windows ZIP size: 13.632.318 bytes

Android:
- artifacts/android/Droply-1.0.0-arm64-release.apk
- SHA-256: A694FA6EFFC021743FAA577E1CC2AE5BE13E6F15F6ECB611125DB4446B0F52B1
- Assinatura: Android Debug. O APK é para validação interna, não para distribuição oficial.

## Limitações aceitas no encerramento

1. A transferência foi validada por sockets locais, mas não houve teste físico entre aparelhos em Wi-Fi.
2. O cofre nativo Android/Linux foi compilado, mas não testado em matriz física de aparelhos/ambientes gráficos.
3. A versão atual não tem progresso percentual de rede, pausa, retomada ou cancelamento após o início; o histórico é volátil.
4. A distribuição Linux precisa de nova execução do GitLab CI com as alterações desta entrega. A autenticação GitLab não estava disponível na sessão de fechamento.
5. O projeto ainda não tem licença open source escolhida. O repositório GitLab permanece privado.
6. O APK usa assinatura Debug; uma keystore de produção não foi criada.
7. Nenhum arquivo foi publicado no site ou em release público.

## Decisão final

O ciclo de desenvolvimento da versão 1.0.0 está encerrado. As limitações acima permanecem como avisos do release candidate e não foram ocultadas nem registradas como testes concluídos. Não há nova fase de desenvolvimento planejada para este encerramento.
