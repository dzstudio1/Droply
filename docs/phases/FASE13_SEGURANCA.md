# Fase 13 — Segurança completa da comunicação e dispositivos confiáveis

Data: 2026-12-02
Status: CONCLUÍDA NO CÓDIGO — testes automatizados aprovados; teste físico e auditoria externa não fazem parte do encerramento 1.0.0

## Identidade e armazenamento

- O ID do aparelho é criado uma vez e salvo no cofre seguro do sistema operacional.
- O registro de pares confirmados, incluindo chaves de sessão, é serializado e salvo como segredo do cofre nativo.
- Windows: backend nativo de credenciais do sistema.
- Linux: Secret Service compatível (por exemplo, GNOME Keyring ou serviço equivalente).
- Android: backend nativo Android do keyring.
- A inicialização valida o conteúdo restaurado e compara o fingerprint com a chave salva.
- Se o cofre estiver indisponível ou os dados estiverem inválidos, a camada de confiança falha de forma fechada. Não há fallback para arquivo de texto puro.
- Se a persistência falhar durante confirmação/revogação, o estado em memória é revertido para o estado anterior.

## Pareamento e confiança

- X25519 para acordo efêmero de segredo.
- Transcript inclui IDs, nomes, chaves públicas e nonces dos dois aparelhos.
- HKDF-SHA256 deriva a chave de sessão.
- SAS de seis dígitos deve ser comparado nos dois aparelhos.
- Fingerprint SHA-256 permite conferência adicional.
- Código incorreto, oferta inválida, chave pública inválida e pareamento consigo mesmo são rejeitados.
- A interface lista os dispositivos confiáveis e permite revogar um vínculo.
- A revogação remove e persiste a retirada da chave no cofre do sistema.

## Proteção do transporte

- Cada direção de comunicação deriva uma chave de transporte distinta a partir da chave de sessão.
- XChaCha20-Poly1305 protege manifesto, blocos e ACK.
- Cada mensagem tem nonce aleatório de 24 bytes.
- AAD vincula remetente, destinatário, tipo, sequência e desafio da conexão.
- O desafio aleatório por TCP vincula o fluxo à conexão atual e dificulta replay de uma captura anterior.
- O receptor só aceita peers presentes no cofre de confiança.
- Os segredos e chaves permanecem no núcleo Rust; não são expostos pelas bindings ao Dart.

## Testes

- Pareamento dos dois lados deriva a mesma chave e SAS.
- Rejeição de código incorreto, AAD incorreto e ciphertext adulterado.
- Exportação/restauração do cofre em JSON, validação de fingerprint e revogação.
- Testes TCP validam peer confiável, recusa de peer não confiável e desafio de conexão.
- 14 testes da crate de segurança e 12 testes de transferência aprovados na suíte Rust.

## Limitações

- O acesso depende do serviço nativo de credenciais estar disponível e desbloqueado. No Linux, um ambiente sem Secret Service não poderá parear nem transferir; as chaves não serão salvas sem proteção.
- Backend Android foi compilado; o teste físico de persistência e reinstalação ainda depende de aparelho.
- A verificação automatizada não substitui auditoria externa de segurança.
- O histórico de transferências ainda não é persistente.

Resultado: identidade estável, cofre seguro, revogação e canal TCP autenticado implementados.