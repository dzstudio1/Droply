//! Protocolo binario inicial do Droply.
//!
//! Formato do frame:
//! - 4 bytes: assinatura DPLY
//! - 2 bytes: versao em big-endian
//! - 1 byte: tipo da mensagem
//! - 4 bytes: tamanho do payload em big-endian
//! - N bytes: payload
//!
//! O protocolo nao implementa transporte de rede, criptografia
//! ou autenticacao. Esses recursos pertencem a fases posteriores.

use std::convert::TryFrom;
use std::fmt;

pub const MAGIC: [u8; 4] = *b"DPLY";
pub const PROTOCOL_VERSION: u16 = 1;
pub const HEADER_SIZE: usize = 11;
pub const MAX_PAYLOAD_SIZE: usize = 8 * 1024 * 1024;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum MessageType {
    Hello = 1,
    HelloAck = 2,
    TransferRequest = 3,
    TransferAccept = 4,
    TransferReject = 5,
    TransferChunk = 6,
    TransferComplete = 7,
    TransferCancel = 8,
    Error = 9,
    Ping = 10,
    Pong = 11,
}

impl TryFrom<u8> for MessageType {
    type Error = ProtocolError;

    fn try_from(value: u8) -> Result<Self, <MessageType as TryFrom<u8>>::Error> {
        match value {
            1 => Ok(Self::Hello),
            2 => Ok(Self::HelloAck),
            3 => Ok(Self::TransferRequest),
            4 => Ok(Self::TransferAccept),
            5 => Ok(Self::TransferReject),
            6 => Ok(Self::TransferChunk),
            7 => Ok(Self::TransferComplete),
            8 => Ok(Self::TransferCancel),
            9 => Ok(Self::Error),
            10 => Ok(Self::Ping),
            11 => Ok(Self::Pong),
            _ => Err(ProtocolError::UnknownMessageType(value)),
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum ProtocolError {
    InvalidMagic,
    UnsupportedVersion(u16),
    UnknownMessageType(u8),
    PayloadTooLarge(usize),
    InvalidFrameLength,
    InvalidUtf8,
    InvalidField,
}

impl fmt::Display for ProtocolError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::InvalidMagic => write!(f, "Assinatura do protocolo invalida"),
            Self::UnsupportedVersion(v) => write!(f, "Versao nao suportada: {v}"),
            Self::UnknownMessageType(v) => write!(f, "Tipo de mensagem desconhecido: {v}"),
            Self::PayloadTooLarge(v) => write!(f, "Payload excede o limite: {v} bytes"),
            Self::InvalidFrameLength => write!(f, "Tamanho do frame invalido"),
            Self::InvalidUtf8 => write!(f, "Texto UTF-8 invalido"),
            Self::InvalidField => write!(f, "Campo invalido"),
        }
    }
}

impl std::error::Error for ProtocolError {}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Frame {
    pub version: u16,
    pub message_type: MessageType,
    pub payload: Vec<u8>,
}

impl Frame {
    pub fn new(message_type: MessageType, payload: Vec<u8>) -> Result<Self, ProtocolError> {
        if payload.len() > MAX_PAYLOAD_SIZE {
            return Err(ProtocolError::PayloadTooLarge(payload.len()));
        }

        Ok(Self {
            version: PROTOCOL_VERSION,
            message_type,
            payload,
        })
    }

    pub fn encode(&self) -> Result<Vec<u8>, ProtocolError> {
        if self.version != PROTOCOL_VERSION {
            return Err(ProtocolError::UnsupportedVersion(self.version));
        }

        if self.payload.len() > MAX_PAYLOAD_SIZE {
            return Err(ProtocolError::PayloadTooLarge(self.payload.len()));
        }

        let length = u32::try_from(self.payload.len())
            .map_err(|_| ProtocolError::PayloadTooLarge(self.payload.len()))?;

        let mut output = Vec::with_capacity(HEADER_SIZE + self.payload.len());

        output.extend_from_slice(&MAGIC);
        output.extend_from_slice(&self.version.to_be_bytes());
        output.push(self.message_type as u8);
        output.extend_from_slice(&length.to_be_bytes());
        output.extend_from_slice(&self.payload);

        Ok(output)
    }

    pub fn decode(bytes: &[u8]) -> Result<Self, ProtocolError> {
        if bytes.len() < HEADER_SIZE {
            return Err(ProtocolError::InvalidFrameLength);
        }

        if bytes[0..4] != MAGIC {
            return Err(ProtocolError::InvalidMagic);
        }

        let version = u16::from_be_bytes([bytes[4], bytes[5]]);

        if version != PROTOCOL_VERSION {
            return Err(ProtocolError::UnsupportedVersion(version));
        }

        let message_type = MessageType::try_from(bytes[6])?;

        let payload_length = u32::from_be_bytes([bytes[7], bytes[8], bytes[9], bytes[10]]) as usize;

        if payload_length > MAX_PAYLOAD_SIZE {
            return Err(ProtocolError::PayloadTooLarge(payload_length));
        }

        if bytes.len() != HEADER_SIZE + payload_length {
            return Err(ProtocolError::InvalidFrameLength);
        }

        Ok(Self {
            version,
            message_type,
            payload: bytes[HEADER_SIZE..].to_vec(),
        })
    }
}

/// Codifica uma string como campo UTF-8 prefixado por tamanho u32.
pub fn encode_string(value: &str) -> Result<Vec<u8>, ProtocolError> {
    let bytes = value.as_bytes();

    if bytes.len() > MAX_PAYLOAD_SIZE {
        return Err(ProtocolError::PayloadTooLarge(bytes.len()));
    }

    let length = u32::try_from(bytes.len()).map_err(|_| ProtocolError::InvalidField)?;

    let mut output = Vec::with_capacity(4 + bytes.len());
    output.extend_from_slice(&length.to_be_bytes());
    output.extend_from_slice(bytes);

    Ok(output)
}

/// Decodifica uma string UTF-8 prefixada por tamanho u32.
pub fn decode_string(bytes: &[u8]) -> Result<String, ProtocolError> {
    if bytes.len() < 4 {
        return Err(ProtocolError::InvalidFrameLength);
    }

    let length = u32::from_be_bytes([bytes[0], bytes[1], bytes[2], bytes[3]]) as usize;

    if length > MAX_PAYLOAD_SIZE {
        return Err(ProtocolError::PayloadTooLarge(length));
    }

    if bytes.len() != 4 + length {
        return Err(ProtocolError::InvalidFrameLength);
    }

    let value = std::str::from_utf8(&bytes[4..]).map_err(|_| ProtocolError::InvalidUtf8)?;

    Ok(value.to_owned())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn frame_round_trip() {
        let original = Frame::new(MessageType::TransferRequest, b"arquivo.bin".to_vec()).unwrap();

        let encoded = original.encode().unwrap();
        let decoded = Frame::decode(&encoded).unwrap();

        assert_eq!(decoded, original);
    }

    #[test]
    fn rejects_invalid_magic() {
        let mut bytes = Frame::new(MessageType::Ping, vec![])
            .unwrap()
            .encode()
            .unwrap();

        bytes[0] = b'X';

        assert_eq!(Frame::decode(&bytes), Err(ProtocolError::InvalidMagic));
    }

    #[test]
    fn rejects_unknown_message_type() {
        let mut bytes = Frame::new(MessageType::Ping, vec![])
            .unwrap()
            .encode()
            .unwrap();

        bytes[6] = 255;

        assert_eq!(
            Frame::decode(&bytes),
            Err(ProtocolError::UnknownMessageType(255))
        );
    }

    #[test]
    fn rejects_truncated_frame() {
        assert_eq!(
            Frame::decode(&[b'D', b'P']),
            Err(ProtocolError::InvalidFrameLength)
        );
    }

    #[test]
    fn string_round_trip() {
        let original = "Droply - transferência";
        let encoded = encode_string(original).unwrap();

        assert_eq!(decode_string(&encoded).unwrap(), original);
    }

    #[test]
    fn rejects_invalid_utf8() {
        let bytes = [0, 0, 0, 1, 255];

        assert_eq!(decode_string(&bytes), Err(ProtocolError::InvalidUtf8));
    }

    #[test]
    fn rejects_wrong_payload_length() {
        let bytes = [
            b'D',
            b'P',
            b'L',
            b'Y',
            0,
            1,
            MessageType::Ping as u8,
            0,
            0,
            0,
            5,
            1,
            2,
        ];

        assert_eq!(
            Frame::decode(&bytes),
            Err(ProtocolError::InvalidFrameLength)
        );
    }
}
