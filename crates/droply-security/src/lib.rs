// Droply - Fase 07: criptografia autenticada e pareamento com confirmacao visual.
// X25519 estabelece o segredo; HKDF-SHA256 deriva a chave; XChaCha20-Poly1305
// protege as mensagens. O codigo SAS deve ser comparado nos dois dispositivos.

use chacha20poly1305::{
    aead::{rand_core::RngCore, Aead, KeyInit, OsRng, Payload},
    XChaCha20Poly1305, XNonce,
};
use hkdf::Hkdf;
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use std::fmt;
use x25519_dalek::{PublicKey, StaticSecret};

pub const SECRET_SIZE: usize = 32;
pub const NONCE_SIZE: usize = 24;
pub const KEY_SIZE: usize = 32;
const PAIRING_VERSION: u8 = 1;

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum SecurityError {
    InvalidSecret,
    KeyDerivationFailed,
    EncryptionFailed,
    DecryptionFailed,
    InvalidPairingOffer,
    PairingWithSelf,
    InvalidPeerKey,
    PairingNotPrepared,
    ConfirmationMismatch,
    PairingEncodingFailed,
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
            Self::InvalidPairingOffer => write!(formatter, "Invalid or unsupported pairing offer"),
            Self::PairingWithSelf => write!(formatter, "A device cannot pair with itself"),
            Self::InvalidPeerKey => write!(formatter, "Peer public key is invalid"),
            Self::PairingNotPrepared => write!(
                formatter,
                "A peer offer must be verified before confirmation"
            ),
            Self::ConfirmationMismatch => write!(formatter, "The verification code does not match"),
            Self::PairingEncodingFailed => write!(formatter, "Could not encode the pairing offer"),
        }
    }
}

impl std::error::Error for SecurityError {}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct EncryptedMessage {
    pub nonce: [u8; NONCE_SIZE],
    pub ciphertext: Vec<u8>,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct PairingOffer {
    pub version: u8,
    pub device_id: String,
    pub device_name: String,
    pub public_key: String,
    pub nonce: String,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PairingPreview {
    pub peer_device_id: String,
    pub peer_device_name: String,
    pub verification_code: String,
    pub fingerprint: String,
}

#[derive(Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct PairingMaterial {
    pub peer_device_id: String,
    pub peer_device_name: String,
    pub verification_code: String,
    pub fingerprint: String,
    pub session_key: [u8; KEY_SIZE],
}

struct PendingPairing {
    preview: PairingPreview,
    session_key: [u8; KEY_SIZE],
}

pub struct PairingSession {
    local_offer: PairingOffer,
    secret: StaticSecret,
    pending: Option<PendingPairing>,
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

fn encode_hex(bytes: &[u8]) -> String {
    const HEX: &[u8; 16] = b"0123456789abcdef";
    let mut output = String::with_capacity(bytes.len() * 2);
    for byte in bytes {
        output.push(HEX[(byte >> 4) as usize] as char);
        output.push(HEX[(byte & 0x0f) as usize] as char);
    }
    output
}

fn decode_hex_32(value: &str) -> Result<[u8; 32], SecurityError> {
    if value.len() != 64 {
        return Err(SecurityError::InvalidPairingOffer);
    }

    let mut output = [0u8; 32];
    for (index, slot) in output.iter_mut().enumerate() {
        let start = index * 2;
        *slot = u8::from_str_radix(&value[start..start + 2], 16)
            .map_err(|_| SecurityError::InvalidPairingOffer)?;
    }
    Ok(output)
}

fn validate_device_fields(device_id: &str, device_name: &str) -> Result<(), SecurityError> {
    if device_id.trim().is_empty()
        || device_id.len() > 64
        || device_id.contains('|')
        || device_id.chars().any(char::is_control)
        || device_name.trim().is_empty()
        || device_name.len() > 128
        || device_name.contains('|')
        || device_name.chars().any(char::is_control)
    {
        return Err(SecurityError::InvalidPairingOffer);
    }
    Ok(())
}

fn push_field(target: &mut Vec<u8>, field: &[u8]) {
    target.extend_from_slice(&(field.len() as u32).to_be_bytes());
    target.extend_from_slice(field);
}

impl PairingSession {
    pub fn new(device_id: String, device_name: String) -> Result<Self, SecurityError> {
        validate_device_fields(&device_id, &device_name)?;

        let secret = StaticSecret::from(generate_secret());
        let public_key = PublicKey::from(&secret);
        let nonce = generate_secret();

        let local_offer = PairingOffer {
            version: PAIRING_VERSION,
            device_id,
            device_name,
            public_key: encode_hex(public_key.as_bytes()),
            nonce: encode_hex(&nonce),
        };

        Ok(Self {
            local_offer,
            secret,
            pending: None,
        })
    }

    pub fn offer_json(&self) -> Result<String, SecurityError> {
        serde_json::to_string(&self.local_offer).map_err(|_| SecurityError::PairingEncodingFailed)
    }

    pub fn prepare_peer(&mut self, peer_offer_json: &str) -> Result<PairingPreview, SecurityError> {
        let peer: PairingOffer = serde_json::from_str(peer_offer_json)
            .map_err(|_| SecurityError::InvalidPairingOffer)?;

        if peer.version != PAIRING_VERSION {
            return Err(SecurityError::InvalidPairingOffer);
        }
        validate_device_fields(&peer.device_id, &peer.device_name)?;

        if peer.device_id == self.local_offer.device_id {
            return Err(SecurityError::PairingWithSelf);
        }

        let peer_public_bytes = decode_hex_32(&peer.public_key)?;
        let peer_nonce = decode_hex_32(&peer.nonce)?;
        let peer_public = PublicKey::from(peer_public_bytes);
        let shared_secret = self.secret.diffie_hellman(&peer_public);

        if shared_secret.as_bytes().iter().all(|byte| *byte == 0) {
            return Err(SecurityError::InvalidPeerKey);
        }

        let local_public = decode_hex_32(&self.local_offer.public_key)?;
        let local_nonce = decode_hex_32(&self.local_offer.nonce)?;
        let mut transcript = b"DROPly-PAIRING-TRANSCRIPT-v1".to_vec();

        if local_public <= peer_public_bytes {
            push_field(&mut transcript, self.local_offer.device_id.as_bytes());
            push_field(&mut transcript, self.local_offer.device_name.as_bytes());
            push_field(&mut transcript, &local_public);
            push_field(&mut transcript, &local_nonce);
            push_field(&mut transcript, peer.device_id.as_bytes());
            push_field(&mut transcript, peer.device_name.as_bytes());
            push_field(&mut transcript, &peer_public_bytes);
            push_field(&mut transcript, &peer_nonce);
        } else {
            push_field(&mut transcript, peer.device_id.as_bytes());
            push_field(&mut transcript, peer.device_name.as_bytes());
            push_field(&mut transcript, &peer_public_bytes);
            push_field(&mut transcript, &peer_nonce);
            push_field(&mut transcript, self.local_offer.device_id.as_bytes());
            push_field(&mut transcript, self.local_offer.device_name.as_bytes());
            push_field(&mut transcript, &local_public);
            push_field(&mut transcript, &local_nonce);
        }

        let transcript_hash = Sha256::digest(&transcript);
        let hkdf = Hkdf::<Sha256>::new(Some(&transcript_hash), shared_secret.as_bytes());

        let mut session_key = [0u8; KEY_SIZE];
        hkdf.expand(b"droply-session-key-v1", &mut session_key)
            .map_err(|_| SecurityError::KeyDerivationFailed)?;

        let mut code_bytes = [0u8; 4];
        hkdf.expand(b"droply-pairing-confirmation-v1", &mut code_bytes)
            .map_err(|_| SecurityError::KeyDerivationFailed)?;
        let verification_code = format!("{:06}", u32::from_be_bytes(code_bytes) % 1_000_000);

        let preview = PairingPreview {
            peer_device_id: peer.device_id,
            peer_device_name: peer.device_name,
            verification_code,
            fingerprint: fingerprint(&session_key),
        };

        self.pending = Some(PendingPairing {
            preview: preview.clone(),
            session_key,
        });

        Ok(preview)
    }

    pub fn confirm(&mut self, displayed_code: &str) -> Result<PairingMaterial, SecurityError> {
        let pending = self
            .pending
            .as_ref()
            .ok_or(SecurityError::PairingNotPrepared)?;
        if displayed_code.len() != 6
            || !displayed_code.bytes().all(|byte| byte.is_ascii_digit())
            || displayed_code != pending.preview.verification_code
        {
            return Err(SecurityError::ConfirmationMismatch);
        }

        let pending = self
            .pending
            .take()
            .ok_or(SecurityError::PairingNotPrepared)?;
        Ok(PairingMaterial {
            peer_device_id: pending.preview.peer_device_id,
            peer_device_name: pending.preview.peer_device_name,
            verification_code: pending.preview.verification_code,
            fingerprint: pending.preview.fingerprint,
            session_key: pending.session_key,
        })
    }
}

struct PendingVaultSession {
    session: PairingSession,
    created_at: std::time::Instant,
}

#[derive(Default)]
pub struct PairingVault {
    pending: std::collections::HashMap<String, PendingVaultSession>,
    paired: std::collections::HashMap<String, PairingMaterial>,
}

impl PairingVault {
    pub fn start(
        &mut self,
        device_id: String,
        device_name: String,
    ) -> Result<Vec<String>, SecurityError> {
        use std::time::Duration;

        self.pending
            .retain(|_, pending| pending.created_at.elapsed() <= Duration::from_secs(600));

        let session = PairingSession::new(device_id, device_name)?;
        let offer = session.offer_json()?;
        let session_id = fingerprint(&generate_secret());
        self.pending.insert(
            session_id.clone(),
            PendingVaultSession {
                session,
                created_at: std::time::Instant::now(),
            },
        );

        Ok(vec![session_id, offer])
    }

    pub fn prepare(
        &mut self,
        session_id: &str,
        peer_offer_json: &str,
    ) -> Result<PairingPreview, SecurityError> {
        use std::time::Duration;

        let is_expired = self
            .pending
            .get(session_id)
            .map(|pending| pending.created_at.elapsed() > Duration::from_secs(600))
            .unwrap_or(true);

        if is_expired {
            self.pending.remove(session_id);
            return Err(SecurityError::PairingNotPrepared);
        }

        self.pending
            .get_mut(session_id)
            .ok_or(SecurityError::PairingNotPrepared)?
            .session
            .prepare_peer(peer_offer_json)
    }

    pub fn confirm(
        &mut self,
        session_id: &str,
        displayed_code: &str,
    ) -> Result<String, SecurityError> {
        use std::time::Duration;

        let is_expired = self
            .pending
            .get(session_id)
            .map(|pending| pending.created_at.elapsed() > Duration::from_secs(600))
            .unwrap_or(true);

        if is_expired {
            self.pending.remove(session_id);
            return Err(SecurityError::PairingNotPrepared);
        }

        let material = self
            .pending
            .get_mut(session_id)
            .ok_or(SecurityError::PairingNotPrepared)?
            .session
            .confirm(displayed_code)?;

        self.pending.remove(session_id);
        let result = format!(
            "{}|{}|{}",
            material.peer_device_id, material.peer_device_name, material.fingerprint
        );
        self.paired
            .insert(material.peer_device_id.clone(), material);
        Ok(result)
    }

    pub fn list_paired(&self) -> Vec<String> {
        let mut devices: Vec<String> = self
            .paired
            .values()
            .map(|pairing| {
                format!(
                    "{}|{}|{}",
                    pairing.peer_device_id, pairing.peer_device_name, pairing.fingerprint
                )
            })
            .collect();
        devices.sort();
        devices
    }

    /// Retorna a chave apenas para uso interno entre crates Rust.
    pub fn session_key_for_peer(&self, peer_device_id: &str) -> Option<[u8; KEY_SIZE]> {
        self.paired
            .get(peer_device_id)
            .map(|pairing| pairing.session_key)
    }

    pub fn remove_paired(&mut self, peer_device_id: &str) -> bool {
        self.paired.remove(peer_device_id).is_some()
    }

    /// Serializa os pares para serem armazenados exclusivamente no cofre nativo do SO.
    pub fn export_secure_json(&self) -> Result<String, SecurityError> {
        let pairs: Vec<&PairingMaterial> = self.paired.values().collect();
        serde_json::to_string(&pairs).map_err(|_| SecurityError::PairingEncodingFailed)
    }

    /// Restaura dados lidos do cofre nativo e rejeita registros inconsistentes.
    pub fn restore_secure_json(&mut self, json: &str) -> Result<(), SecurityError> {
        let pairs: Vec<PairingMaterial> =
            serde_json::from_str(json).map_err(|_| SecurityError::InvalidPairingOffer)?;
        let mut restored = std::collections::HashMap::new();

        for pairing in pairs {
            validate_device_fields(&pairing.peer_device_id, &pairing.peer_device_name)?;
            if pairing.fingerprint != fingerprint(&pairing.session_key) {
                return Err(SecurityError::InvalidPairingOffer);
            }
            restored.insert(pairing.peer_device_id.clone(), pairing);
        }

        self.paired = restored;
        Ok(())
    }
}

pub struct SessionCipher {
    cipher: XChaCha20Poly1305,
}

impl SessionCipher {
    pub fn new(shared_secret: &[u8], salt: &[u8], context: &[u8]) -> Result<Self, SecurityError> {
        let key = derive_key(shared_secret, salt, context)?;
        Self::from_key(&key)
    }

    /// Constrói um cipher a partir da chave de sessão já derivada pelo pareamento.
    pub fn from_key(key: &[u8; KEY_SIZE]) -> Result<Self, SecurityError> {
        let cipher = XChaCha20Poly1305::new_from_slice(key)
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
        let cipher = SessionCipher::new(&test_secret(), b"salt", b"droply-session").unwrap();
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
        let cipher = SessionCipher::new(&test_secret(), b"salt", b"droply-session").unwrap();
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

    #[test]
    fn pairing_offers_derive_the_same_session_and_code() {
        let mut first = PairingSession::new("desktop-01".into(), "Droply Desktop".into()).unwrap();
        let mut second = PairingSession::new("phone-01".into(), "Droply Phone".into()).unwrap();
        let first_offer = first.offer_json().unwrap();
        let second_offer = second.offer_json().unwrap();

        let first_preview = first.prepare_peer(&second_offer).unwrap();
        let second_preview = second.prepare_peer(&first_offer).unwrap();

        assert_eq!(
            first_preview.verification_code,
            second_preview.verification_code
        );
        assert_eq!(first_preview.fingerprint, second_preview.fingerprint);

        let first_material = first.confirm(&first_preview.verification_code).unwrap();
        let second_material = second.confirm(&second_preview.verification_code).unwrap();
        assert_eq!(first_material.session_key, second_material.session_key);
    }

    #[test]
    fn pairing_requires_matching_confirmation_code() {
        let mut first = PairingSession::new("desktop-01".into(), "Droply Desktop".into()).unwrap();
        let second = PairingSession::new("phone-01".into(), "Droply Phone".into()).unwrap();
        let preview = first.prepare_peer(&second.offer_json().unwrap()).unwrap();

        assert_eq!(
            first.confirm("000000"),
            Err(SecurityError::ConfirmationMismatch)
        );
        assert_eq!(
            first
                .confirm(&preview.verification_code)
                .unwrap()
                .peer_device_id,
            "phone-01"
        );
    }

    #[test]
    fn pairing_rejects_self_and_malformed_offers() {
        let mut session =
            PairingSession::new("desktop-01".into(), "Droply Desktop".into()).unwrap();
        let own_offer = session.offer_json().unwrap();
        assert_eq!(
            session.prepare_peer(&own_offer),
            Err(SecurityError::PairingWithSelf)
        );
        assert_eq!(
            session.prepare_peer("{not-json"),
            Err(SecurityError::InvalidPairingOffer)
        );
    }

    #[test]
    fn paired_session_keys_encrypt_across_devices() {
        let mut first = PairingSession::new("desktop-01".into(), "Droply Desktop".into()).unwrap();
        let mut second = PairingSession::new("phone-01".into(), "Droply Phone".into()).unwrap();
        let first_preview = first.prepare_peer(&second.offer_json().unwrap()).unwrap();
        let second_preview = second.prepare_peer(&first.offer_json().unwrap()).unwrap();
        let first_key = first
            .confirm(&first_preview.verification_code)
            .unwrap()
            .session_key;
        let second_key = second
            .confirm(&second_preview.verification_code)
            .unwrap()
            .session_key;

        let first_cipher = SessionCipher::new(&first_key, b"droply-session", b"pair-test").unwrap();
        let second_cipher =
            SessionCipher::new(&second_key, b"droply-session", b"pair-test").unwrap();
        let message = first_cipher.encrypt(b"hello peer", b"droply-v1").unwrap();

        assert_eq!(
            second_cipher.decrypt(&message, b"droply-v1").unwrap(),
            b"hello peer"
        );
    }

    #[test]
    fn pairing_vault_lists_only_confirmed_devices() {
        let mut desktop = PairingVault::default();
        let mut phone = PairingVault::default();

        let desktop_start = desktop
            .start("desktop-01".into(), "Droply Desktop".into())
            .unwrap();
        let phone_start = phone
            .start("phone-01".into(), "Droply Phone".into())
            .unwrap();

        let desktop_preview = desktop.prepare(&desktop_start[0], &phone_start[1]).unwrap();
        let phone_preview = phone.prepare(&phone_start[0], &desktop_start[1]).unwrap();

        assert_eq!(
            desktop_preview.verification_code,
            phone_preview.verification_code
        );
        assert!(desktop.list_paired().is_empty());
        assert!(phone.list_paired().is_empty());

        desktop
            .confirm(&desktop_start[0], &desktop_preview.verification_code)
            .unwrap();
        phone
            .confirm(&phone_start[0], &phone_preview.verification_code)
            .unwrap();

        assert_eq!(desktop.list_paired().len(), 1);
        assert_eq!(phone.list_paired().len(), 1);
        assert!(desktop.list_paired()[0].starts_with("phone-01|Droply Phone|"));
        assert!(phone.list_paired()[0].starts_with("desktop-01|Droply Desktop|"));
    }

    #[test]
    fn secure_vault_export_restore_and_revoke_preserve_only_trusted_keys() {
        let mut first = PairingVault::default();
        let mut second = PairingVault::default();

        let first_start = first
            .start("desktop-02".into(), "Droply Desktop".into())
            .unwrap();
        let second_start = second
            .start("phone-02".into(), "Droply Phone".into())
            .unwrap();

        let first_preview = first.prepare(&first_start[0], &second_start[1]).unwrap();
        let second_preview = second.prepare(&second_start[0], &first_start[1]).unwrap();
        first
            .confirm(&first_start[0], &first_preview.verification_code)
            .unwrap();
        second
            .confirm(&second_start[0], &second_preview.verification_code)
            .unwrap();

        let first_key = first.session_key_for_peer("phone-02").unwrap();
        let second_key = second.session_key_for_peer("desktop-02").unwrap();
        let exported = first.export_secure_json().unwrap();

        let mut restored = PairingVault::default();
        restored.restore_secure_json(&exported).unwrap();

        assert_eq!(restored.session_key_for_peer("phone-02"), Some(first_key));
        assert_eq!(restored.list_paired().len(), 1);
        assert!(restored.restore_secure_json("{invalid").is_err());
        assert_eq!(restored.session_key_for_peer("phone-02"), Some(first_key));

        assert!(restored.remove_paired("phone-02"));
        assert!(restored.session_key_for_peer("phone-02").is_none());

        // A sessão do outro lado deriva a mesma chave, usada apenas no núcleo Rust.
        assert_eq!(first_key, second_key);
    }
}
