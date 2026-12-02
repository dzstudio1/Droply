# Fase 07 — Segurança e privacidade

Data de encerramento da implementação: 2026-12-02
Status: CONCLUÍDA NO NÚCLEO CRIPTOGRÁFICO E NO FLUXO DE PAREAMENTO

## Entregas

- Segredos aleatórios gerados pela fonte criptográfica do sistema.
- Troca efêmera de chaves X25519.
- Ofertas de pareamento em JSON contendo versão, ID/nome do dispositivo, chave pública e nonce aleatório.
- Validação de versão, tamanho, codificação e campos das ofertas.
- Segredo compartilhado derivado via X25519; chave zero é rejeitada.
- Transcript de pareamento vincula IDs, nomes, chaves públicas e nonces dos dois aparelhos.
- Derivação da chave de sessão por HKDF-SHA256.
- Código de confirmação visual SAS de seis dígitos, derivado separadamente.
- Fingerprint SHA-256 da chave de sessão para conferência adicional.
- Confirmação recusada se o código apresentado não corresponder ao código calculado.
- Pareamento com o próprio dispositivo e ofertas malformadas são rejeitados.
- XChaCha20-Poly1305 com nonce aleatório de 24 bytes e AAD para criptografia autenticada.
- Registro de pares confirmados no núcleo Rust; as chaves não são devolvidas à camada Dart.
- Sessões pendentes expiram após 10 minutos.

## Fluxo de pareamento disponível

1. O dispositivo cria sua oferta efêmera.
2. O usuário compartilha a oferta com o outro aparelho.
3. O outro aparelho prepara o pareamento e calcula o mesmo código SAS.
4. Os usuários comparam os seis dígitos nos dois dispositivos.
5. O vínculo só é confirmado quando o usuário informa o código correto.
6. O registro Rust guarda a chave de sessão e expõe à interface apenas metadados e fingerprint.

A interface atual usa copiar/colar para trocar as ofertas. A troca automática pela rede depende do transporte da Fase 12.

## Arquivos principais

- `crates/droply-security/Cargo.toml`
- `crates/droply-security/src/lib.rs`
- `crates/droply-bridge/src/api/simple.rs`
- `apps/client/lib/services/droply_native_service.dart`
- `apps/client/lib/features/devices/devices_page.dart`

## Testes e evidências

- 13 testes da crate `droply-security` aprovados.
- Testes verificam igualdade do SAS e da chave nos dois lados.
- Teste de criptografia entre chaves de sessão derivadas pelos dois dispositivos.
- Testes rejeitam código incorreto, chave curta, oferta inválida, pareamento consigo mesmo, AAD incorreto e ciphertext adulterado.
- Teste do PairingVault confirma que só pares confirmados aparecem na lista.
- Suíte completa Rust aprovada em 2026-12-02.

## Limites explícitos — próximos marcos

- O registro de pares e as chaves ficam em memória durante a execução atual do aplicativo; armazenamento persistente protegido pelo sistema operacional será implementado na Fase 13.
- A chave de sessão já é derivada e mantida em Rust, mas o canal TCP/QUIC ainda não a utiliza. A integração criptográfica ao transporte será concluída na Fase 13.
- Proteção contra replay, rotação/expiração de sessões e política completa de confiança serão validadas na Fase 13.
- A validação criptográfica automatizada não substitui uma auditoria externa de segurança.

Resultado: primitives criptográficas e pareamento autenticado por SAS implementados e testados. A segurança completa da transferência em rede continua sendo escopo da Fase 13.
