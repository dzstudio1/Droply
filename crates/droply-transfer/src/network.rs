//! Transferência TCP autenticada entre dispositivos previamente pareados.
//! O manifesto e cada bloco são protegidos por XChaCha20-Poly1305.

use droply_security::{generate_secret, SessionCipher, NONCE_SIZE};
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use std::fs::{self, File, OpenOptions};
use std::io::{self, Read, Write};
use std::net::{SocketAddr, TcpStream};
use std::path::{Path, PathBuf};
use std::time::{Duration, SystemTime, UNIX_EPOCH};

const MAGIC: [u8; 4] = *b"DPNT";
const VERSION: u16 = 1;
const CHUNK_SIZE: usize = 256 * 1024;
const MAX_NAME_BYTES: usize = 255;
const MAX_ID_BYTES: usize = 64;
const MAX_MANIFEST_BYTES: usize = 4096;
const MAX_CHUNK_CIPHERTEXT: usize = CHUNK_SIZE + 64;
pub const MAX_NETWORK_FILE_SIZE: u64 = 50 * 1024 * 1024 * 1024;
const CONNECT_TIMEOUT: Duration = Duration::from_secs(10);
const IO_TIMEOUT: Duration = Duration::from_secs(60);

#[derive(Debug, Clone, Serialize, Deserialize)]
struct TransferManifest {
    file_name: String,
    size: u64,
    sha256: String,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NetworkTransferReport {
    pub peer_device_id: String,
    pub file_name: String,
    pub bytes_transferred: u64,
    pub sha256: String,
    pub destination: Option<PathBuf>,
}

fn validate_id(value: &str) -> io::Result<()> {
    if value.is_empty()
        || value.len() > MAX_ID_BYTES
        || value.contains('|')
        || value.chars().any(char::is_control)
    {
        return Err(io::Error::new(
            io::ErrorKind::InvalidInput,
            "Identificador de dispositivo inválido",
        ));
    }
    Ok(())
}

fn validate_file_name(value: &str) -> io::Result<()> {
    if value.is_empty()
        || value.len() > MAX_NAME_BYTES
        || value == "."
        || value == ".."
        || value.contains('/')
        || value.contains('\\')
        || value.contains(':')
        || value.contains('|')
        || value.chars().any(char::is_control)
    {
        return Err(io::Error::new(
            io::ErrorKind::InvalidData,
            "Nome de arquivo inválido",
        ));
    }
    Ok(())
}

fn transfer_cipher(
    key: &[u8; 32],
    sender_id: &str,
    receiver_id: &str,
) -> Result<SessionCipher, String> {
    let mut context = b"droply-tcp-direction-v1".to_vec();
    context.extend_from_slice(&(sender_id.len() as u16).to_be_bytes());
    context.extend_from_slice(sender_id.as_bytes());
    context.extend_from_slice(&(receiver_id.len() as u16).to_be_bytes());
    context.extend_from_slice(receiver_id.as_bytes());

    SessionCipher::new(key, b"droply-network-transfer-v1", &context)
        .map_err(|error| error.to_string())
}

fn associated_data(
    label: &[u8],
    sender_id: &str,
    receiver_id: &str,
    sequence: u64,
    transfer_challenge: &[u8],
) -> Vec<u8> {
    let mut aad = b"DROPly-NETWORK-FRAME-v1".to_vec();
    aad.extend_from_slice(&(label.len() as u16).to_be_bytes());
    aad.extend_from_slice(label);
    aad.extend_from_slice(&(sender_id.len() as u16).to_be_bytes());
    aad.extend_from_slice(sender_id.as_bytes());
    aad.extend_from_slice(&(receiver_id.len() as u16).to_be_bytes());
    aad.extend_from_slice(receiver_id.as_bytes());
    aad.extend_from_slice(&sequence.to_be_bytes());
    aad.extend_from_slice(&(transfer_challenge.len() as u16).to_be_bytes());
    aad.extend_from_slice(transfer_challenge);
    aad
}

fn write_encrypted<W: Write>(
    writer: &mut W,
    cipher: &SessionCipher,
    plaintext: &[u8],
    aad: &[u8],
) -> Result<(), String> {
    let message = cipher
        .encrypt(plaintext, aad)
        .map_err(|error| error.to_string())?;
    let length = u32::try_from(message.ciphertext.len())
        .map_err(|_| "Bloco criptografado muito grande".to_owned())?;

    writer
        .write_all(&message.nonce)
        .map_err(|error| error.to_string())?;
    writer
        .write_all(&length.to_be_bytes())
        .map_err(|error| error.to_string())?;
    writer
        .write_all(&message.ciphertext)
        .map_err(|error| error.to_string())?;
    Ok(())
}

fn read_encrypted<R: Read>(
    reader: &mut R,
    cipher: &SessionCipher,
    aad: &[u8],
    max_ciphertext: usize,
) -> Result<Vec<u8>, String> {
    let mut nonce = [0u8; NONCE_SIZE];
    reader
        .read_exact(&mut nonce)
        .map_err(|error| error.to_string())?;

    let mut length_bytes = [0u8; 4];
    reader
        .read_exact(&mut length_bytes)
        .map_err(|error| error.to_string())?;
    let length = u32::from_be_bytes(length_bytes) as usize;

    if length < 16 || length > max_ciphertext {
        return Err("Tamanho de bloco criptografado inválido".to_owned());
    }

    let mut ciphertext = vec![0u8; length];
    reader
        .read_exact(&mut ciphertext)
        .map_err(|error| error.to_string())?;

    cipher
        .decrypt(
            &droply_security::EncryptedMessage { nonce, ciphertext },
            aad,
        )
        .map_err(|error| error.to_string())
}

fn sha256_file(path: &Path) -> Result<String, String> {
    let mut file = File::open(path).map_err(|error| error.to_string())?;
    let mut hasher = Sha256::new();
    let mut buffer = [0u8; CHUNK_SIZE];

    loop {
        let count = file.read(&mut buffer).map_err(|error| error.to_string())?;
        if count == 0 {
            break;
        }
        hasher.update(&buffer[..count]);
    }

    Ok(hex(&hasher.finalize()))
}

fn hex(bytes: &[u8]) -> String {
    const DIGITS: &[u8; 16] = b"0123456789abcdef";
    let mut output = String::with_capacity(bytes.len() * 2);
    for byte in bytes {
        output.push(DIGITS[(byte >> 4) as usize] as char);
        output.push(DIGITS[(byte & 0x0f) as usize] as char);
    }
    output
}

fn unique_destination(directory: &Path, original_name: &str) -> PathBuf {
    let original = Path::new(original_name);
    let stem = original.file_stem().unwrap_or_default().to_string_lossy();
    let extension = original
        .extension()
        .map(|item| item.to_string_lossy().to_string());

    for index in 0u32..10_000 {
        let candidate_name = if index == 0 {
            original_name.to_owned()
        } else if let Some(ext) = &extension {
            format!("{stem} ({index}).{ext}")
        } else {
            format!("{stem} ({index})")
        };
        let candidate = directory.join(candidate_name);
        if !candidate.exists() {
            return candidate;
        }
    }

    directory.join(format!("received-{}.bin", timestamp_nonce()))
}

fn timestamp_nonce() -> String {
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap_or_default()
        .as_nanos();
    format!("{}-{nanos}", std::process::id())
}

fn create_temp_file(directory: &Path, file_name: &str) -> Result<(PathBuf, File), String> {
    for _ in 0..32 {
        let temp_path = directory.join(format!(".{file_name}.{}.part", timestamp_nonce()));
        match OpenOptions::new()
            .write(true)
            .create_new(true)
            .open(&temp_path)
        {
            Ok(file) => return Ok((temp_path, file)),
            Err(error) if error.kind() == io::ErrorKind::AlreadyExists => continue,
            Err(error) => return Err(error.to_string()),
        }
    }
    Err("Não foi possível criar um arquivo temporário exclusivo".to_owned())
}

fn publish_without_overwrite(
    temp_path: &Path,
    directory: &Path,
    file_name: &str,
) -> Result<PathBuf, String> {
    for _ in 0..10_000 {
        let destination = unique_destination(directory, file_name);
        match fs::hard_link(temp_path, &destination) {
            Ok(()) => {
                fs::remove_file(temp_path).map_err(|error| error.to_string())?;
                return Ok(destination);
            }
            Err(error) if error.kind() == io::ErrorKind::AlreadyExists => continue,
            Err(_) => {
                // Fallback portátil: create_new impede sobrescrita mesmo em FS sem hard-link.
                let mut target = match OpenOptions::new()
                    .write(true)
                    .create_new(true)
                    .open(&destination)
                {
                    Ok(file) => file,
                    Err(create_error) if create_error.kind() == io::ErrorKind::AlreadyExists => {
                        continue
                    }
                    Err(create_error) => return Err(create_error.to_string()),
                };
                let copy_result = (|| -> io::Result<()> {
                    let mut source = File::open(temp_path)?;
                    io::copy(&mut source, &mut target)?;
                    target.sync_all()?;
                    Ok(())
                })();

                if let Err(copy_error) = copy_result {
                    drop(target);
                    let _ = fs::remove_file(&destination);
                    return Err(copy_error.to_string());
                }

                drop(target);
                fs::remove_file(temp_path).map_err(|remove_error| remove_error.to_string())?;
                return Ok(destination);
            }
        }
    }
    Err("Não foi possível escolher um nome de destino sem sobrescrever arquivos".to_owned())
}

/// Envia um arquivo para um dispositivo que já foi pareado.
pub fn send_file_tcp(
    address: SocketAddr,
    source_path: &Path,
    local_device_id: &str,
    peer_device_id: &str,
    session_key: &[u8; 32],
) -> Result<NetworkTransferReport, String> {
    validate_id(local_device_id).map_err(|error| error.to_string())?;
    validate_id(peer_device_id).map_err(|error| error.to_string())?;

    let metadata = fs::metadata(source_path).map_err(|error| error.to_string())?;
    if !metadata.is_file() {
        return Err("A origem precisa ser um arquivo regular".to_owned());
    }
    if metadata.len() > MAX_NETWORK_FILE_SIZE {
        return Err("O arquivo excede o limite de transferência de 50 GiB".to_owned());
    }

    let file_name = source_path
        .file_name()
        .ok_or_else(|| "Nome de arquivo inválido".to_owned())?
        .to_string_lossy()
        .to_string();
    validate_file_name(&file_name).map_err(|error| error.to_string())?;

    let manifest = TransferManifest {
        file_name: file_name.clone(),
        size: metadata.len(),
        sha256: sha256_file(source_path)?,
    };
    let manifest_bytes = serde_json::to_vec(&manifest).map_err(|error| error.to_string())?;
    if manifest_bytes.len() > MAX_MANIFEST_BYTES {
        return Err("Manifesto de transferência muito grande".to_owned());
    }

    let cipher = transfer_cipher(session_key, local_device_id, peer_device_id)?;
    let ack_cipher = transfer_cipher(session_key, peer_device_id, local_device_id)?;
    let mut stream = TcpStream::connect_timeout(&address, CONNECT_TIMEOUT)
        .map_err(|error| format!("Não foi possível conectar a {address}: {error}"))?;
    stream
        .set_read_timeout(Some(IO_TIMEOUT))
        .map_err(|error| error.to_string())?;
    stream
        .set_write_timeout(Some(IO_TIMEOUT))
        .map_err(|error| error.to_string())?;
    stream
        .set_nodelay(true)
        .map_err(|error| error.to_string())?;

    stream
        .write_all(&MAGIC)
        .map_err(|error| error.to_string())?;
    stream
        .write_all(&VERSION.to_be_bytes())
        .map_err(|error| error.to_string())?;
    stream
        .write_all(&(local_device_id.len() as u16).to_be_bytes())
        .map_err(|error| error.to_string())?;
    stream
        .write_all(&(peer_device_id.len() as u16).to_be_bytes())
        .map_err(|error| error.to_string())?;
    stream
        .write_all(local_device_id.as_bytes())
        .map_err(|error| error.to_string())?;
    stream
        .write_all(peer_device_id.as_bytes())
        .map_err(|error| error.to_string())?;

    // O receptor escolhe um desafio novo por conexão para impedir replay de uma sessão antiga.
    let challenge_aad = associated_data(b"challenge", peer_device_id, local_device_id, 0, &[]);
    let challenge = read_encrypted(&mut stream, &ack_cipher, &challenge_aad, 64)?;
    if challenge.len() != 32 {
        return Err("Desafio anti-replay inválido".to_owned());
    }

    let manifest_aad = associated_data(b"manifest", local_device_id, peer_device_id, 0, &challenge);
    write_encrypted(&mut stream, &cipher, &manifest_bytes, &manifest_aad)?;

    let mut input = File::open(source_path).map_err(|error| error.to_string())?;
    let mut remaining = manifest.size;
    let mut sequence = 0u64;
    let mut buffer = vec![0u8; CHUNK_SIZE];

    while remaining > 0 {
        let requested = remaining.min(CHUNK_SIZE as u64) as usize;
        input
            .read_exact(&mut buffer[..requested])
            .map_err(|error| error.to_string())?;
        let aad = associated_data(
            b"chunk",
            local_device_id,
            peer_device_id,
            sequence,
            &challenge,
        );
        write_encrypted(&mut stream, &cipher, &buffer[..requested], &aad)?;
        remaining -= requested as u64;
        sequence = sequence
            .checked_add(1)
            .ok_or_else(|| "Sequência de blocos excedida".to_owned())?;
    }

    let ack_aad = associated_data(b"ack", peer_device_id, local_device_id, 0, &challenge);
    let ack = read_encrypted(&mut stream, &ack_cipher, &ack_aad, 256)?;

    if ack.len() != 34 || &ack[..2] != b"OK" || hex(&ack[2..]) != manifest.sha256 {
        return Err("O dispositivo remoto não confirmou a integridade do arquivo".to_owned());
    }

    Ok(NetworkTransferReport {
        peer_device_id: peer_device_id.to_owned(),
        file_name,
        bytes_transferred: manifest.size,
        sha256: manifest.sha256,
        destination: None,
    })
}

/// Recebe um arquivo; a função de chave só deve retornar chaves de pares confiáveis.
pub fn receive_file_tcp<F>(
    mut stream: TcpStream,
    local_device_id: &str,
    destination_dir: &Path,
    mut key_for_peer: F,
) -> Result<NetworkTransferReport, String>
where
    F: FnMut(&str) -> Option<[u8; 32]>,
{
    validate_id(local_device_id).map_err(|error| error.to_string())?;
    stream
        .set_read_timeout(Some(IO_TIMEOUT))
        .map_err(|error| error.to_string())?;
    stream
        .set_write_timeout(Some(IO_TIMEOUT))
        .map_err(|error| error.to_string())?;
    stream
        .set_nodelay(true)
        .map_err(|error| error.to_string())?;

    let mut magic = [0u8; 4];
    stream
        .read_exact(&mut magic)
        .map_err(|error| error.to_string())?;
    if magic != MAGIC {
        return Err("Assinatura da transferência inválida".to_owned());
    }

    let mut version_bytes = [0u8; 2];
    stream
        .read_exact(&mut version_bytes)
        .map_err(|error| error.to_string())?;
    if u16::from_be_bytes(version_bytes) != VERSION {
        return Err("Versão da transferência não suportada".to_owned());
    }

    let mut sender_len_bytes = [0u8; 2];
    let mut receiver_len_bytes = [0u8; 2];
    stream
        .read_exact(&mut sender_len_bytes)
        .map_err(|error| error.to_string())?;
    stream
        .read_exact(&mut receiver_len_bytes)
        .map_err(|error| error.to_string())?;
    let sender_len = u16::from_be_bytes(sender_len_bytes) as usize;
    let receiver_len = u16::from_be_bytes(receiver_len_bytes) as usize;
    if sender_len == 0
        || sender_len > MAX_ID_BYTES
        || receiver_len == 0
        || receiver_len > MAX_ID_BYTES
    {
        return Err("Identificadores de rede inválidos".to_owned());
    }

    let mut sender_bytes = vec![0u8; sender_len];
    let mut receiver_bytes = vec![0u8; receiver_len];
    stream
        .read_exact(&mut sender_bytes)
        .map_err(|error| error.to_string())?;
    stream
        .read_exact(&mut receiver_bytes)
        .map_err(|error| error.to_string())?;
    let sender_id = String::from_utf8(sender_bytes).map_err(|error| error.to_string())?;
    let receiver_id = String::from_utf8(receiver_bytes).map_err(|error| error.to_string())?;
    validate_id(&sender_id).map_err(|error| error.to_string())?;
    validate_id(&receiver_id).map_err(|error| error.to_string())?;

    if receiver_id != local_device_id || sender_id == local_device_id {
        return Err("A transferência não é destinada a este dispositivo".to_owned());
    }

    let key = key_for_peer(&sender_id)
        .ok_or_else(|| "Dispositivo não pareado ou sem chave confiável".to_owned())?;

    // Desafio aleatório por conexão: uma gravação TCP antiga não autentica uma sessão nova.
    let challenge = generate_secret();
    let challenge_cipher = transfer_cipher(&key, &receiver_id, &sender_id)?;
    let challenge_aad = associated_data(b"challenge", &receiver_id, &sender_id, 0, &[]);
    write_encrypted(&mut stream, &challenge_cipher, &challenge, &challenge_aad)?;

    let receive_cipher = transfer_cipher(&key, &sender_id, &receiver_id)?;
    let manifest_aad = associated_data(b"manifest", &sender_id, &receiver_id, 0, &challenge);
    let manifest_bytes = read_encrypted(
        &mut stream,
        &receive_cipher,
        &manifest_aad,
        MAX_MANIFEST_BYTES + 64,
    )?;
    let manifest: TransferManifest =
        serde_json::from_slice(&manifest_bytes).map_err(|error| error.to_string())?;

    validate_file_name(&manifest.file_name).map_err(|error| error.to_string())?;
    if manifest.size > MAX_NETWORK_FILE_SIZE || manifest.sha256.len() != 64 {
        return Err("Manifesto contém tamanho ou hash inválido".to_owned());
    }
    if !manifest.sha256.bytes().all(|byte| byte.is_ascii_hexdigit()) {
        return Err("Hash SHA-256 inválido".to_owned());
    }

    fs::create_dir_all(destination_dir).map_err(|error| error.to_string())?;
    let directory = fs::canonicalize(destination_dir).map_err(|error| error.to_string())?;
    let (temp_path, mut output) = create_temp_file(&directory, &manifest.file_name)?;
    let receive_result = (|| -> Result<NetworkTransferReport, String> {
        let mut hasher = Sha256::new();
        let mut remaining = manifest.size;
        let mut sequence = 0u64;

        while remaining > 0 {
            let aad = associated_data(b"chunk", &sender_id, &receiver_id, sequence, &challenge);
            let plaintext =
                read_encrypted(&mut stream, &receive_cipher, &aad, MAX_CHUNK_CIPHERTEXT)?;
            let expected = remaining.min(CHUNK_SIZE as u64) as usize;
            if plaintext.len() != expected {
                return Err("Bloco recebido possui comprimento inesperado".to_owned());
            }

            output
                .write_all(&plaintext)
                .map_err(|error| error.to_string())?;
            hasher.update(&plaintext);
            remaining -= plaintext.len() as u64;
            sequence = sequence
                .checked_add(1)
                .ok_or_else(|| "Sequência de blocos excedida".to_owned())?;
        }

        output.flush().map_err(|error| error.to_string())?;
        output.sync_all().map_err(|error| error.to_string())?;
        drop(output);

        let actual_digest = hasher.finalize();
        let actual_hash = hex(&actual_digest);
        if actual_hash != manifest.sha256.to_ascii_lowercase() {
            return Err("SHA-256 não confere; arquivo descartado".to_owned());
        }

        let destination = publish_without_overwrite(&temp_path, &directory, &manifest.file_name)?;
        let ack_aad = associated_data(b"ack", &receiver_id, &sender_id, 0, &challenge);
        let mut ack = b"OK".to_vec();
        ack.extend_from_slice(&actual_digest);
        write_encrypted(&mut stream, &challenge_cipher, &ack, &ack_aad)?;

        Ok(NetworkTransferReport {
            peer_device_id: sender_id.clone(),
            file_name: manifest.file_name.clone(),
            bytes_transferred: manifest.size,
            sha256: actual_hash,
            destination: Some(destination),
        })
    })();

    if receive_result.is_err() {
        let _ = fs::remove_file(&temp_path);
    }
    receive_result
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::net::{Shutdown, TcpListener};
    use std::thread;
    use std::time::Instant;

    fn test_dir(name: &str) -> PathBuf {
        let dir = std::env::temp_dir().join(format!("droply-net-{name}-{}", timestamp_nonce()));
        fs::create_dir_all(&dir).unwrap();
        dir
    }

    #[test]
    fn secure_tcp_transfer_authenticates_peer_and_verifies_sha256() {
        let source_dir = test_dir("source");
        let dest_dir = test_dir("dest");
        let source = source_dir.join("network-file.bin");
        let bytes: Vec<u8> = (0..900_123).map(|index| (index % 251) as u8).collect();
        fs::write(&source, &bytes).unwrap();

        let listener = TcpListener::bind("127.0.0.1:0").unwrap();
        let address = listener.local_addr().unwrap();
        let key = [0x5a; 32];
        let server_key = key;
        let server_dest = dest_dir.clone();

        let server = thread::spawn(move || {
            let (stream, _) = listener.accept().unwrap();
            receive_file_tcp(stream, "phone-01", &server_dest, |peer_id| {
                if peer_id == "desktop-01" {
                    Some(server_key)
                } else {
                    None
                }
            })
            .unwrap()
        });

        let sent = send_file_tcp(address, &source, "desktop-01", "phone-01", &key).unwrap();
        let received = server.join().unwrap();

        assert_eq!(sent.bytes_transferred, bytes.len() as u64);
        assert_eq!(received.sha256, sent.sha256);
        assert_eq!(fs::read(received.destination.unwrap()).unwrap(), bytes);

        fs::remove_dir_all(source_dir).unwrap();
        fs::remove_dir_all(dest_dir).unwrap();
    }

    #[test]
    fn rejects_unpaired_sender_before_writing_a_file() {
        let destination = test_dir("unpaired");
        let listener = TcpListener::bind("127.0.0.1:0").unwrap();
        let address = listener.local_addr().unwrap();
        let server_dest = destination.clone();

        let server = thread::spawn(move || {
            let (stream, _) = listener.accept().unwrap();
            receive_file_tcp(stream, "phone-01", &server_dest, |_| None)
        });

        let source_dir = test_dir("unpaired-source");
        let source = source_dir.join("secret.txt");
        fs::write(&source, b"private").unwrap();
        let send_result = send_file_tcp(address, &source, "desktop-01", "phone-01", &[7; 32]);
        let receive_result = server.join().unwrap();

        assert!(send_result.is_err() || receive_result.is_err());
        assert_eq!(fs::read_dir(&destination).unwrap().count(), 0);

        fs::remove_dir_all(source_dir).unwrap();
        fs::remove_dir_all(destination).unwrap();
    }

    #[test]
    fn rejects_unsafe_file_names() {
        assert!(validate_file_name("../outside.txt").is_err());
        assert!(validate_file_name("folder\\secret.txt").is_err());
        assert!(validate_file_name("safe.txt").is_ok());
    }

    #[test]
    fn associated_data_is_bound_to_fresh_connection_challenge() {
        let old_challenge = [1u8; 32];
        let new_challenge = [2u8; 32];
        let old_aad = associated_data(b"manifest", "desktop-01", "phone-01", 0, &old_challenge);
        let new_aad = associated_data(b"manifest", "desktop-01", "phone-01", 0, &new_challenge);
        assert_ne!(old_aad, new_aad);
    }

    #[test]
    fn stress_secure_tcp_transfer_256_mib_verifies_sha256() {
        const SIZE_MIB: usize = 256;

        let source_dir = test_dir("stress-source");
        let destination_dir = test_dir("stress-destination");
        let source = source_dir.join("stress-256-mib.bin");
        let mut file = File::create(&source).unwrap();
        let mut block = vec![0u8; 1024 * 1024];

        for block_index in 0..SIZE_MIB {
            for (offset, byte) in block.iter_mut().enumerate() {
                *byte = ((block_index + offset) % 251) as u8;
            }
            file.write_all(&block).unwrap();
        }
        file.sync_all().unwrap();
        drop(file);

        let listener = TcpListener::bind("127.0.0.1:0").unwrap();
        let address = listener.local_addr().unwrap();
        let key = [0x3c; 32];
        let server_destination = destination_dir.clone();

        let server = thread::spawn(move || {
            let (stream, _) = listener.accept().unwrap();
            receive_file_tcp(stream, "phone-stress", &server_destination, |peer_id| {
                (peer_id == "desktop-stress").then_some(key)
            })
            .unwrap()
        });

        let started = Instant::now();
        let sent = send_file_tcp(address, &source, "desktop-stress", "phone-stress", &key).unwrap();
        let received = server.join().unwrap();
        let elapsed = started.elapsed();

        let received_path = received.destination.unwrap();
        assert_eq!(sent.bytes_transferred, (SIZE_MIB * 1024 * 1024) as u64);
        assert_eq!(received.bytes_transferred, sent.bytes_transferred);
        assert_eq!(received.sha256, sent.sha256);
        assert_eq!(sha256_file(&received_path).unwrap(), sent.sha256);

        let throughput_mib_s = SIZE_MIB as f64 / elapsed.as_secs_f64();
        eprintln!(
            "DPNT_LOOPBACK_STRESS: {SIZE_MIB} MiB, {:.2} MiB/s, SHA-256 verified",
            throughput_mib_s
        );

        fs::remove_dir_all(source_dir).unwrap();
        fs::remove_dir_all(destination_dir).unwrap();
    }

    #[test]
    fn interrupted_tcp_receive_discards_partial_file() {
        let destination = test_dir("interrupted");
        let listener = TcpListener::bind("127.0.0.1:0").unwrap();
        let address = listener.local_addr().unwrap();
        let key = [0x6d; 32];

        let sender = thread::spawn(move || {
            let mut stream = TcpStream::connect(address).unwrap();
            let sender_id = "desktop-01";
            let receiver_id = "phone-01";

            stream.write_all(&MAGIC).unwrap();
            stream.write_all(&VERSION.to_be_bytes()).unwrap();
            stream
                .write_all(&(sender_id.len() as u16).to_be_bytes())
                .unwrap();
            stream
                .write_all(&(receiver_id.len() as u16).to_be_bytes())
                .unwrap();
            stream.write_all(sender_id.as_bytes()).unwrap();
            stream.write_all(receiver_id.as_bytes()).unwrap();

            let challenge_cipher = transfer_cipher(&key, receiver_id, sender_id).unwrap();
            let challenge_aad = associated_data(b"challenge", receiver_id, sender_id, 0, &[]);
            let challenge =
                read_encrypted(&mut stream, &challenge_cipher, &challenge_aad, 64).unwrap();
            assert_eq!(challenge.len(), 32);

            let cipher = transfer_cipher(&key, sender_id, receiver_id).unwrap();
            let manifest = TransferManifest {
                file_name: "interrupted.bin".to_owned(),
                size: (CHUNK_SIZE * 2) as u64,
                sha256: "00".repeat(32),
            };
            let manifest_bytes = serde_json::to_vec(&manifest).unwrap();
            let manifest_aad = associated_data(b"manifest", sender_id, receiver_id, 0, &challenge);
            write_encrypted(&mut stream, &cipher, &manifest_bytes, &manifest_aad).unwrap();

            let first_chunk = vec![0xa5; CHUNK_SIZE];
            let chunk_aad = associated_data(b"chunk", sender_id, receiver_id, 0, &challenge);
            write_encrypted(&mut stream, &cipher, &first_chunk, &chunk_aad).unwrap();

            stream.shutdown(Shutdown::Both).unwrap();
        });

        let (stream, _) = listener.accept().unwrap();
        let receive_result = receive_file_tcp(stream, "phone-01", &destination, |peer_id| {
            (peer_id == "desktop-01").then_some(key)
        });

        sender.join().unwrap();
        assert!(receive_result.is_err());
        assert_eq!(fs::read_dir(&destination).unwrap().count(), 0);

        fs::remove_dir_all(destination).unwrap();
    }
}
