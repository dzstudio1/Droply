// Droply - Fase 07: Fundamentos de seguranca e privacidade.
// HKDF-SHA256 para derivacao de chaves.
// XChaCha20-Poly1305 para criptografia autenticada.

use chacha20poly1305::{
    aead::{rand_core::RngCore, Aead, KeyInit, OsRng, Payload},
    XChaCha20Poly1305, XNonce,
};
use hkdf::Hkdf;
use sha2::{Digest, Sha256};
use std::fmt;

pub const SECRET_SIZE: usize = 32;
pub const NONCE_SIZE: usize = 24;
pub const KEY_SIZE: usize = 32;

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum SecurityError {
    InvalidSecret,
    KeyDerivationFailed,
    EncryptionFailed,
    DecryptionFailed,
}

impl fmt::Display for SecurityError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::InvalidSecret => {
                write!(formatter, "Shared secret must contain at least 16 bytes")
            }
            Self::KeyDerivationFailed => write!(formatter, "Key derivation failed"),
            Self::EncryptionFailed => write!(formatter, "Encryption failed"),
            Self::DecryptionFailed => {
                write!(formatter, "Decryption failed or authentication failed")
            }
        }
    }
}

impl std::error::Error for SecurityError {}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct EncryptedMessage {
    pub nonce: [u8; NONCE_SIZE],
    pub ciphertext: Vec<u8>,
}

pub fn generate_secret() -> [u8; SECRET_SIZE] {
    let mut secret = [0u8; SECRET_SIZE];
    OsRng.fill_bytes(&mut secret);
    secret
}

pub fn derive_key(
    shared_secret: &[u8],
    salt: &[u8],
    context: &[u8],
) -> Result<[u8; KEY_SIZE], SecurityError> {
    if shared_secret.len() < 16 {
        return Err(SecurityError::InvalidSecret);
    }

    let hkdf = Hkdf::<Sha256>::new(Some(salt), shared_secret);
    let mut key = [0u8; KEY_SIZE];

    hkdf.expand(context, &mut key)
        .map_err(|_| SecurityError::KeyDerivationFailed)?;

    Ok(key)
}

pub fn fingerprint(data: &[u8]) -> String {
    let digest = Sha256::digest(data);

    digest.iter().map(|byte| format!("{byte:02x}")).collect()
}

pub struct SessionCipher {
    cipher: XChaCha20Poly1305,
}

impl SessionCipher {
    pub fn new(shared_secret: &[u8], salt: &[u8], context: &[u8]) -> Result<Self, SecurityError> {
        let key = derive_key(shared_secret, salt, context)?;

        let cipher = XChaCha20Poly1305::new_from_slice(&key)
            .map_err(|_| SecurityError::KeyDerivationFailed)?;

        Ok(Self { cipher })
    }

    pub fn encrypt(
        &self,
        plaintext: &[u8],
        associated_data: &[u8],
    ) -> Result<EncryptedMessage, SecurityError> {
        let mut nonce = [0u8; NONCE_SIZE];
        OsRng.fill_bytes(&mut nonce);

        let encrypted = self
            .cipher
            .encrypt(
                XNonce::from_slice(&nonce),
                Payload {
                    msg: plaintext,
                    aad: associated_data,
                },
            )
            .map_err(|_| SecurityError::EncryptionFailed)?;

        Ok(EncryptedMessage {
            nonce,
            ciphertext: encrypted,
        })
    }

    pub fn decrypt(
        &self,
        message: &EncryptedMessage,
        associated_data: &[u8],
    ) -> Result<Vec<u8>, SecurityError> {
        self.cipher
            .decrypt(
                XNonce::from_slice(&message.nonce),
                Payload {
                    msg: &message.ciphertext,
                    aad: associated_data,
                },
            )
            .map_err(|_| SecurityError::DecryptionFailed)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn test_secret() -> [u8; SECRET_SIZE] {
        [42u8; SECRET_SIZE]
    }

    #[test]
    fn generated_secret_has_expected_size() {
        let secret = generate_secret();
        assert_eq!(secret.len(), SECRET_SIZE);
        assert!(secret.iter().any(|byte| *byte != 0));
    }

    #[test]
    fn derives_repeatable_key() {
        let secret = test_secret();

        let first = derive_key(&secret, b"droply-salt", b"droply-session").unwrap();
        let second = derive_key(&secret, b"droply-salt", b"droply-session").unwrap();

        assert_eq!(first, second);
    }

    #[test]
    fn different_contexts_produce_different_keys() {
        let secret = test_secret();

        let first = derive_key(&secret, b"salt", b"session-a").unwrap();
        let second = derive_key(&secret, b"salt", b"session-b").unwrap();

        assert_ne!(first, second);
    }

    #[test]
    fn rejects_short_secret() {
        assert_eq!(
            derive_key(b"short", b"salt", b"context"),
            Err(SecurityError::InvalidSecret)
        );
    }

    #[test]
    fn encrypts_and_decrypts_message() {
        let secret = test_secret();
        let cipher = SessionCipher::new(&secret, b"salt", b"droply-session").unwrap();

        let original = b"Droply secure transfer";
        let encrypted = cipher.encrypt(original, b"file-metadata").unwrap();
        let decrypted = cipher.decrypt(&encrypted, b"file-metadata").unwrap();

        assert_eq!(decrypted, original);
        assert_ne!(encrypted.ciphertext, original);
    }

    #[test]
    fn rejects_wrong_associated_data() {
        let secret = test_secret();
        let cipher = SessionCipher::new(&secret, b"salt", b"droply-session").unwrap();

        let encrypted = cipher
            .encrypt(b"private data", b"correct-metadata")
            .unwrap();

        assert_eq!(
            cipher.decrypt(&encrypted, b"wrong-metadata"),
            Err(SecurityError::DecryptionFailed)
        );
    }

    #[test]
    fn rejects_tampered_ciphertext() {
        let secret = test_secret();
        let cipher = SessionCipher::new(&secret, b"salt", b"droply-session").unwrap();

        let mut encrypted = cipher.encrypt(b"private data", b"metadata").unwrap();
        encrypted.ciphertext[0] ^= 0x01;

        assert_eq!(
            cipher.decrypt(&encrypted, b"metadata"),
            Err(SecurityError::DecryptionFailed)
        );
    }

    #[test]
    fn fingerprint_is_repeatable() {
        let first = fingerprint(b"droply-device");
        let second = fingerprint(b"droply-device");

        assert_eq!(first, second);
        assert_eq!(first.len(), 64);
    }
}
