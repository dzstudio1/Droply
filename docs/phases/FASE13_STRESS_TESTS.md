# Fase 13 — evidências de stress, recuperação e segurança

Data da execução: 2026-12-03

## Verificações automatizadas

| Verificação | Resultado |
|---|---|
| Rust workspace | 44 testes aprovados no estado final do workspace |
| droply-transfer | 14/14 testes aprovados após as novas coberturas |
| Transferência TCP criptografada de 256 MiB | Aprovada em loopback |
| SHA-256 de origem, ACK e destino | Correspondente |
| Interrupção abrupta após primeiro bloco | Erro detectado e arquivo parcial removido |
| Arquivos publicados após interrupção | Nenhum |
| Clippy com -D warnings | Aprovado no estado final do workspace |
| cargo fmt --check | Aprovado no estado final do workspace |
| cargo audit | Exit code 0; nenhuma vulnerabilidade conhecida |
| Flutter analyze | Sem problemas |
| Flutter tests | 38/38 aprovados |
| Integração Flutter + Rust em Windows | Aprovada no CI Windows |

## Ensaio de carga TCP DPNT

Teste: `stress_secure_tcp_transfer_256_mib_verifies_sha256`.

- Origem e destino: diretórios temporários no mesmo computador Windows.
- Transporte: TCP em loopback.
- Protocolo: DPNT, desafio por conexão, manifesto autenticado e blocos criptografados.
- Tamanho: 256 MiB.
- Resultado: envio e recepção concluídos; hashes SHA-256 iguais; conteúdo do arquivo recebido verificado.
- Taxa observada: 2,47 MiB/s no perfil de testes/debug, medição não representativa do binário Release.
- Arquivos temporários foram apagados ao final do teste.

Este ensaio verifica a implementação TCP em um único computador. Não representa transferência Wi-Fi/Ethernet entre sistemas operacionais nem deve ser usado como benchmark de produção.

## Ensaio de desconexão

Teste: `interrupted_tcp_receive_discards_partial_file`.

O emissor simulado fecha a conexão após enviar um bloco de um arquivo de dois blocos. O receptor retorna erro e remove o arquivo .part. O diretório de destino permanece vazio. A recuperação automática/retomada de bytes não é testada nem prometida; a operação falha sem publicar conteúdo incompleto.

## Auditoria de dependências

Ver detalhes em `docs/security/CARGO_AUDIT.md`. A auditoria RustSec terminou com exit code 0 e nenhuma vulnerabilidade conhecida. Permanecem três avisos informativos de crates Linux sem manutenção no backend Secret Service do keyring; nenhum aviso foi ignorado no pipeline.

## Pendências físicas — não aprovadas

- Matriz DPNT de nove combinações entre Windows, Linux e Android.
- Transferências reais entre dispositivos em rede Wi-Fi/Ethernet.
- Desconexão e reconexão física entre dispositivos.
- Temperatura, consumo de bateria e memória em aparelho Android durante transferência longa.
- Benchmark em build Release e rede real.
- Teste com segundo dispositivo Android e host Linux físico.

**Conclusão da fase:** parcialmente aprovada. Os testes automatizados de carga local, integridade e descarte de transferência interrompida passaram; os critérios de hardware e bateria continuam pendentes.
## Linha de base Android em repouso

Coletada por ADB em 2026-12-03 no Xiaomi 23106RN0DA, Android 15/API 35, com Droply instalado e MainActivity ativa, mas aparelho bloqueado e sem transferência em andamento.

- Bateria: 29%, 3.746 mV, temperatura da bateria 28,0 °C.
- Estado térmico: Thermal Status 0.
- Temperaturas atuais reportadas pelo HAL: CPU/GPU/NPU/SOC/TPU 31,3 °C; superfície 29,766 °C; bateria 28,0 °C.
- Memória do processo Droply: TOTAL PSS 113.034 KiB (~110,4 MiB); TOTAL RSS 213.728 KiB (~208,7 MiB).
- Activity: `com.droply.droply_app/.MainActivity` em primeiro plano, apesar do bloqueio da tela.

Esta é somente uma amostra ociosa pontual. Não mede o consumo incremental da aplicação, autonomia, aquecimento em transferência nem comportamento sob stress. Para isso é necessário repetir a coleta com o aparelho desbloqueado, pareado e transferindo arquivos reais por Wi-Fi.
