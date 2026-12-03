# Droply

Aplicativo multiplataforma de transferência de arquivos entre dispositivos próximos. A interface é desenvolvida em Flutter e o núcleo de comunicação, segurança e transferência em Rust.

**Plataformas planejadas:** Windows x64, Linux x86_64 e Android ARM64.
**Versão em preparação:** 1.0.0-rc.1. Esta versão é uma release candidate, não uma versão estável. A publicação está condicionada às validações físicas e à assinatura Android de produção.

## Recursos

- Descoberta de dispositivos na rede local por UDP broadcast.
- Pareamento por troca manual de ofertas, acordo de chaves X25519 e confirmação de código SAS de seis dígitos.
- Identidade persistente e lista de dispositivos confiáveis.
- Armazenamento de chaves no cofre nativo do sistema e revogação de dispositivos.
- Transferência TCP autenticada e criptografada com XChaCha20-Poly1305.
- Manifesto com nome, tamanho e SHA-256 do arquivo.
- Verificação de integridade antes de publicar o arquivo recebido.
- Arquivos temporários exclusivos e prevenção de sobrescrita.

## Rede

Os dispositivos precisam estar na mesma LAN/Wi-Fi ou possuir rota de rede entre si.

| Protocolo | Porta | Uso |
|---|---:|---|
| UDP | 45821 | Descoberta e anúncios |
| TCP | 45822 | Transferência |

O firewall precisa permitir o tráfego correspondente. Redes de convidados, isolamento de clientes Wi-Fi, VPNs e sub-redes sem rota podem impedir descoberta ou conexão.

## Requisitos

- Rust toolchain estável e Cargo.
- Flutter SDK compatível com o projeto (CI usa Flutter 3.50.1).
- Android SDK/NDK para compilar Android.
- Windows: Visual Studio Build Tools com workload de desenvolvimento C++ para desktop.
- Linux: compilador C/C++, CMake, Ninja, GTK 3 e dependências Flutter Linux.
- Linux em ambiente gráfico: serviço Secret Service compatível e desbloqueado (por exemplo, GNOME Keyring ou KWallet) para o cofre de credenciais.

## Como usar

1. Instale/execute o Droply nos dois dispositivos.
2. Conecte-os à mesma rede local.
3. Em **Dispositivos**, troque as ofertas de pareamento usando **Copiar oferta** e o campo de colagem.
4. Compare o código SAS de seis dígitos nos dois aparelhos e confirme o pareamento em ambos.
5. No receptor, abra **Receber**, selecione o destino e ative o recebimento.
6. No remetente, abra **Enviar**, escolha o arquivo, atualize a busca e envie ao dispositivo confiável.

O pareamento desta versão usa copiar/colar. Chaves privadas e chaves de sessão permanecem no núcleo Rust e no armazenamento seguro nativo.

## Destino dos arquivos recebidos

- **Windows/Linux:** pasta escolhida pelo usuário na tela Receber.
- **Android:** diretório privado externo do aplicativo, em `Android/data/com.droply.droply_app/files/Droply/Received`. A visibilidade depende do gerenciador de arquivos e da versão do Android.

## Segurança

- Acordo de chaves X25519 e derivação HKDF-SHA256.
- SAS de seis dígitos para confirmar o pareamento.
- Mensagens protegidas com XChaCha20-Poly1305.
- Desafio aleatório por conexão, sequência e AAD para vincular as mensagens à sessão.
- Verificação SHA-256 antes da publicação do arquivo.
- Cofre nativo: Windows Credential Manager, Secret Service no Linux e backend nativo Android.
- O aplicativo falha explicitamente quando o cofre não está disponível; não usa armazenamento de chaves em texto puro como fallback.

Para reportar vulnerabilidades, consulte [SECURITY.md](SECURITY.md). Não publique detalhes de uma vulnerabilidade ainda não corrigida em issues públicas.

## Limitações conhecidas

- Pareamento por copiar/colar.
- Histórico de transferências volátil durante a sessão.
- Sem pausa, retomada ou cancelamento depois que a transferência começa.
- Sem indicador percentual detalhado por bloco.
- A matriz física completa entre as nove combinações Windows/Linux/Android ainda não foi aprovada.
- Desempenho e consumo prolongado de bateria ainda precisam de testes com pares físicos.
- Linux requer Secret Service compatível e desbloqueado.
- APK assinado com certificado Debug é somente para validação interna e não deve ser distribuído.

## Compilar e testar

Consulte [docs/BUILDING.md](docs/BUILDING.md) para instruções completas.

Comandos principais:

```powershell
cargo fmt --all -- --check
cargo test --workspace --locked

Set-Location apps/client
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub
```

## Estado do projeto

O núcleo Rust, a interface Flutter e os fluxos principais de pareamento/transferência estão implementados. Nas validações locais mais recentes passaram: 42 testes Rust, Clippy com `-D warnings`, análise Flutter sem problemas, 38 testes Flutter e um teste de integração Flutter + Rust no Windows. O instalador Windows Release foi compilado e passou por instalação, inicialização, atualização por cima e desinstalação, incluindo remoção completa do diretório de teste.

**Ainda não é uma versão estável.** A Fase 12 aguarda a matriz física de transferências DPNT entre Windows, Linux e Android. A Fase 13 ainda precisa de stress/recovery e benchmark físico de memória/bateria. A Fase 14 aguarda os pacotes Linux atualizados e um APK de produção assinado com a keystore existente. As Fases 15–16 têm licença, documentação e workflows preparados, mas dependem de publicação no GitHub e execução real do CI/release.

Consulte:
- [Roadmap](docs/phases/ROADMAP.md)
- [Fase 12 — Comunicação](docs/phases/FASE12_COMUNICACAO.md)
- [Fase 13 — Segurança](docs/phases/FASE13_SEGURANCA.md)
- [Fase 14 — Otimização](docs/phases/FASE14_OTIMIZACAO.md)
- [Fase 15 — Publicação no GitHub](docs/phases/FASE15_GITHUB.md)
- [Fase 16 — Releases e manutenção](docs/phases/FASE16_RELEASES_MANUTENCAO.md)
- [Compilação](docs/BUILDING.md)
- [Contribuição](CONTRIBUTING.md)
- [Histórico de versões](CHANGELOG.md)

## Licença

O Droply é disponibilizado sob dupla licença: **MIT OR Apache-2.0**, à escolha de quem recebe o software. Consulte `LICENSE-MIT` e `LICENSE-APACHE`. A licença de software não concede direitos sobre marcas ou identidade visual do Droply.
