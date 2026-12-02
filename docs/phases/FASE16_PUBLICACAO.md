# Fase 16 — Preparação para publicação

Data: 2026-12-02
Status: ENCERRADA COMO RELEASE CANDIDATE 1.0.0 — arquivos Windows/Android preparados; distribuição pública e release Linux atualizado não realizados

## Artefatos locais preparados

### Windows x64

- EXE: artifacts/windows/Droply-1.0.0-windows-x64.exe (90.624 bytes).
- SHA-256 EXE: F958491CC72C875CE20BB6C8C56A583BD62E809373ED2A06F231272EF8EE445C.
- ZIP portátil: artifacts/windows/Droply-1.0.0-windows-x64.zip (13.632.318 bytes).
- SHA-256 ZIP: 8966DF80AB475FA90D58C9F37083387B765B931B0A8D682F2B157C77225B3AED.
- O EXE depende das DLLs e da pasta data incluídas no ZIP; o ZIP é o pacote recomendado.
- Build Release concluído.
- Smoke test: executável iniciou, permaneceu ativo por 5 segundos e encerrou sem erro.

### Android ARM64

- Arquivo: artifacts/android/Droply-1.0.0-arm64-release.apk
- Tamanho: 20.569.506 bytes.
- SHA-256: A694FA6EFFC021743FAA577E1CC2AE5BE13E6F15F6ECB611125DB4446B0F52B1.
- Application ID: com.droply.droply_app.
- versionName/versionCode: 1.0.0 / 1.
- target/compile SDK: 36.
- Build Release ARM64 concluído.
- Assinatura conferida com apksigner: certificado Android Debug. Este APK é apenas para validação interna e NÃO deve ser distribuído.

### Linux x86_64

O pipeline GitLab existente compila e empacota DEB, AppImage e TAR.GZ em Ubuntu 22.04 e publica SHA256SUMS.txt como artefato de pipeline. Os pacotes anteriores foram gerados antes desta implementação de transferência/segurança e precisam ser regenerados.

A autenticação GitLab não estava disponível na sessão de implementação; por isso, nenhum push nem pipeline foi iniciado. O repositório permanece privado.

## Documentação e manifesto

- README.md atualizado com recursos, portas, requisitos de keyring e limitações.
- packaging/linux/README-LINUX.md atualizado para Secret Service e rede.
- docs/phases/ROADMAP.md atualizado.
- artifacts/RELEASE-CANDIDATE-1.0.0.txt contém tamanhos e hashes.
- artifacts/windows/README-WINDOWS.txt contém instruções de uso.
- artifacts/android/NOTICE-APK-DEBUG.txt sinaliza a assinatura de teste.

## Bloqueios para publicação pública

1. **Licença pendente.** LICENSE_PENDING.txt continua registrando que a licença open source não foi escolhida. O repositório GitLab deve permanecer privado e nenhum release público deve ser criado até o titular escolher e adicionar a licença oficial.
2. **Assinatura Android de produção ausente.** O build atual usa certificado Android Debug. Não distribuir esse APK. Criar e proteger keystore própria, configurar Gradle com secrets externos e gerar APK/AAB assinado.
3. **Validação física pendente.** Executar a matriz Windows/Linux/Android e redes reais definida na Fase 15.
4. **Release Linux atualizado.** Enviar os commits ao GitLab privado, executar o pipeline após autenticar e copiar pacotes atualizados para hospedagem.
5. **Hospedagem/site.** Upload dos arquivos, checksums, versão e notas de lançamento no domínio do projeto ainda não foi executado.

## Checklist antes de liberar ao público

- [ ] Licença escolhida e arquivo oficial adicionado.
- [ ] Revisão final de dependências e avisos de terceiros.
- [ ] Keystore Android de produção criada e protegida.
- [ ] APK/AAB assinado com a chave de produção e assinatura verificada.
- [ ] Builds Windows/Linux/Android testados fisicamente.
- [ ] Pipeline Linux concluído com artefatos atualizados.
- [ ] Checksums dos pacotes recalculados.
- [ ] README e notas de versão revisados.
- [ ] Downloads enviados ao site.
- [ ] Repositório tornado público somente com autorização do titular.

## Decisão de segurança

O projeto permanece privado. Não foram inventadas licença, senha de assinatura, domínio ou publicação pública. O APK com assinatura Debug é apenas artefato de validação.
