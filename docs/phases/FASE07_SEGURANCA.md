# Fase 07 - Seguranca e privacidade

## Implementado
- Geracao de segredo aleatorio com fonte criptografica do sistema.
- Derivacao de chave usando HKDF-SHA256.
- Criptografia autenticada XChaCha20-Poly1305.
- Nonce aleatorio de 24 bytes por mensagem.
- Dados associados autenticados (AAD).
- Fingerprint SHA-256.
- Testes de criptografia, derivacao e deteccao de alteracoes.

## Limites atuais
- A troca segura de segredos entre dispositivos ainda precisa ser integrada.
- A autenticacao de identidade e o pareamento ainda precisam ser implementados.
- O protocolo de rede ainda precisa integrar o canal criptografado.
- O controle de repeticao de mensagens e gerenciamento de sessoes sera integrado nas fases posteriores.

A implementacao fornece primitivas criptograficas. Ela nao deve ser considerada,
isoladamente, um sistema completo de pareamento ou transferencia segura.
