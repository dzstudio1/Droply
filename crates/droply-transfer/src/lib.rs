//! Motor local de transferencia de arquivos do Droply.
//!
//! Implementa copia em blocos, progresso, cancelamento,
//! protecao contra sobrescrita e verificacao FNV-1a de 64 bits.
//!
//! FNV-1a detecta alteracoes acidentais, mas nao e uma funcao
//! criptografica. SHA-256 e autenticacao pertencem a fase 07.

use std::fmt;
use std::fs::{self, File, OpenOptions};
use std::io::{self, Read, Write};
use std::path::{Path, PathBuf};
use std::sync::{
    atomic::{AtomicBool, Ordering},
    Arc,
};
use std::time::{SystemTime, UNIX_EPOCH};

pub mod network;

pub const DEFAULT_CHUNK_SIZE: usize = 256 * 1024;
pub const MAX_CHUNK_SIZE: usize = 8 * 1024 * 1024;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum TransferState {
    Pending,
    Preparing,
    Transferring,
    Verifying,
    Completed,
    Failed,
    Cancelled,
}

#[derive(Debug, Clone)]
pub struct TransferOptions {
    pub chunk_size: usize,
    pub overwrite: bool,
    pub cancellation: Arc<AtomicBool>,
}

impl Default for TransferOptions {
    fn default() -> Self {
        Self {
            chunk_size: DEFAULT_CHUNK_SIZE,
            overwrite: false,
            cancellation: Arc::new(AtomicBool::new(false)),
        }
    }
}

impl TransferOptions {
    pub fn cancel(&self) {
        self.cancellation.store(true, Ordering::Relaxed);
    }

    pub fn is_cancelled(&self) -> bool {
        self.cancellation.load(Ordering::Relaxed)
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TransferReport {
    pub state: TransferState,
    pub bytes_transferred: u64,
    pub total_bytes: u64,
    pub checksum: u64,
    pub source: PathBuf,
    pub destination: PathBuf,
}

#[derive(Debug)]
pub enum TransferError {
    Io(io::Error),
    InvalidChunkSize,
    DestinationExists(PathBuf),
    SourceAndDestinationAreSame,
    Cancelled,
    IntegrityMismatch { expected: u64, actual: u64 },
}

impl fmt::Display for TransferError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Io(error) => write!(f, "Erro de arquivo: {error}"),
            Self::InvalidChunkSize => write!(f, "Tamanho de bloco invalido"),
            Self::DestinationExists(path) => {
                write!(f, "Destino ja existe: {}", path.display())
            }
            Self::SourceAndDestinationAreSame => {
                write!(f, "Origem e destino sao o mesmo arquivo")
            }
            Self::Cancelled => write!(f, "Transferencia cancelada"),
            Self::IntegrityMismatch { expected, actual } => {
                write!(
                    f,
                    "Falha de integridade: esperado {expected:016x}, recebido {actual:016x}"
                )
            }
        }
    }
}

impl std::error::Error for TransferError {}

impl From<io::Error> for TransferError {
    fn from(error: io::Error) -> Self {
        Self::Io(error)
    }
}

#[derive(Debug, Clone, Copy)]
pub struct TransferProgress {
    pub transferred: u64,
    pub total: u64,
}

impl TransferProgress {
    pub fn fraction(&self) -> f64 {
        if self.total == 0 {
            return 1.0;
        }

        (self.transferred as f64 / self.total as f64).clamp(0.0, 1.0)
    }
}

/// Calcula FNV-1a de 64 bits.
pub fn checksum_bytes(bytes: &[u8]) -> u64 {
    let mut hash = 0xcbf29ce484222325u64;

    for byte in bytes {
        hash ^= u64::from(*byte);
        hash = hash.wrapping_mul(0x100000001b3);
    }

    hash
}

/// Gera o caminho temporario no mesmo diretorio do destino.
fn temporary_path(destination: &Path) -> PathBuf {
    let parent = destination.parent().unwrap_or_else(|| Path::new("."));
    let name = destination
        .file_name()
        .unwrap_or_default()
        .to_string_lossy();

    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap_or_default()
        .as_nanos();

    parent.join(format!(
        ".{name}.droply-{}-{nanos}.part",
        std::process::id()
    ))
}

/// Transfere um arquivo local em blocos.
///
/// O destino so e publicado depois da escrita e verificacao.
/// O callback recebe o progresso apos cada bloco.
pub fn transfer_file<F>(
    source: impl AsRef<Path>,
    destination: impl AsRef<Path>,
    options: TransferOptions,
    mut on_progress: F,
) -> Result<TransferReport, TransferError>
where
    F: FnMut(TransferProgress),
{
    let source = source.as_ref().to_path_buf();
    let destination = destination.as_ref().to_path_buf();

    if options.chunk_size == 0 || options.chunk_size > MAX_CHUNK_SIZE {
        return Err(TransferError::InvalidChunkSize);
    }

    if options.is_cancelled() {
        return Err(TransferError::Cancelled);
    }

    let source_metadata = fs::metadata(&source)?;

    if !source_metadata.is_file() {
        return Err(TransferError::Io(io::Error::new(
            io::ErrorKind::InvalidInput,
            "A origem precisa ser um arquivo regular",
        )));
    }

    let total_bytes = source_metadata.len();

    if destination.exists() && !options.overwrite {
        return Err(TransferError::DestinationExists(destination));
    }

    if destination.exists() {
        let source_canonical = fs::canonicalize(&source)?;
        let destination_canonical = fs::canonicalize(&destination)?;

        if source_canonical == destination_canonical {
            return Err(TransferError::SourceAndDestinationAreSame);
        }
    }

    let parent = destination.parent().unwrap_or_else(|| Path::new("."));
    fs::create_dir_all(parent)?;

    let temp = temporary_path(&destination);

    let result = (|| -> Result<TransferReport, TransferError> {
        let mut input = File::open(&source)?;

        let mut output = OpenOptions::new()
            .write(true)
            .create_new(true)
            .open(&temp)?;

        let mut buffer = vec![0u8; options.chunk_size];
        let mut transferred = 0u64;
        let mut hash = 0xcbf29ce484222325u64;

        loop {
            if options.is_cancelled() {
                return Err(TransferError::Cancelled);
            }

            let count = input.read(&mut buffer)?;

            if count == 0 {
                break;
            }

            output.write_all(&buffer[..count])?;

            for byte in &buffer[..count] {
                hash ^= u64::from(*byte);
                hash = hash.wrapping_mul(0x100000001b3);
            }

            transferred += count as u64;

            on_progress(TransferProgress {
                transferred,
                total: total_bytes,
            });
        }

        output.flush()?;
        output.sync_all()?;
        drop(output);

        if options.is_cancelled() {
            return Err(TransferError::Cancelled);
        }

        let mut verification_file = File::open(&temp)?;
        let mut verification_buffer = vec![0u8; options.chunk_size];
        let mut verification_hash = 0xcbf29ce484222325u64;

        loop {
            let count = verification_file.read(&mut verification_buffer)?;

            if count == 0 {
                break;
            }

            for byte in &verification_buffer[..count] {
                verification_hash ^= u64::from(*byte);
                verification_hash = verification_hash.wrapping_mul(0x100000001b3);
            }
        }

        if hash != verification_hash {
            return Err(TransferError::IntegrityMismatch {
                expected: hash,
                actual: verification_hash,
            });
        }

        if options.is_cancelled() {
            return Err(TransferError::Cancelled);
        }

        if destination.exists() {
            if !options.overwrite {
                return Err(TransferError::DestinationExists(destination.clone()));
            }

            fs::remove_file(&destination)?;
        }

        fs::rename(&temp, &destination)?;

        Ok(TransferReport {
            state: TransferState::Completed,
            bytes_transferred: transferred,
            total_bytes,
            checksum: hash,
            source: source.clone(),
            destination: destination.clone(),
        })
    })();

    if result.is_err() {
        let _ = fs::remove_file(&temp);
    }

    result
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::sync::atomic::AtomicU64;

    static NEXT_ID: AtomicU64 = AtomicU64::new(1);

    fn test_directory() -> PathBuf {
        let id = NEXT_ID.fetch_add(1, Ordering::Relaxed);
        let path =
            std::env::temp_dir().join(format!("droply-transfer-test-{}-{id}", std::process::id()));

        fs::create_dir_all(&path).unwrap();
        path
    }

    #[test]
    fn transfers_file_and_verifies_content() {
        let directory = test_directory();
        let source = directory.join("source.bin");
        let destination = directory.join("destination.bin");

        let content = vec![42u8; 900_000];
        fs::write(&source, &content).unwrap();

        let report =
            transfer_file(&source, &destination, TransferOptions::default(), |_| {}).unwrap();

        assert_eq!(report.state, TransferState::Completed);
        assert_eq!(report.bytes_transferred, content.len() as u64);
        assert_eq!(fs::read(&destination).unwrap(), content);

        fs::remove_dir_all(directory).unwrap();
    }

    #[test]
    fn refuses_to_overwrite_by_default() {
        let directory = test_directory();
        let source = directory.join("source.bin");
        let destination = directory.join("destination.bin");

        fs::write(&source, b"new").unwrap();
        fs::write(&destination, b"old").unwrap();

        let result = transfer_file(&source, &destination, TransferOptions::default(), |_| {});

        assert!(matches!(result, Err(TransferError::DestinationExists(_))));

        assert_eq!(fs::read(&destination).unwrap(), b"old");

        fs::remove_dir_all(directory).unwrap();
    }

    #[test]
    fn supports_explicit_overwrite() {
        let directory = test_directory();
        let source = directory.join("source.bin");
        let destination = directory.join("destination.bin");

        fs::write(&source, b"new content").unwrap();
        fs::write(&destination, b"old content").unwrap();

        let options = TransferOptions {
            overwrite: true,
            ..TransferOptions::default()
        };

        transfer_file(&source, &destination, options, |_| {}).unwrap();

        assert_eq!(fs::read(&destination).unwrap(), b"new content");

        fs::remove_dir_all(directory).unwrap();
    }

    #[test]
    fn rejects_invalid_chunk_size() {
        let directory = test_directory();
        let source = directory.join("source.bin");
        let destination = directory.join("destination.bin");

        fs::write(&source, b"content").unwrap();

        let options = TransferOptions {
            chunk_size: 0,
            ..TransferOptions::default()
        };

        let result = transfer_file(&source, &destination, options, |_| {});

        assert!(matches!(result, Err(TransferError::InvalidChunkSize)));

        fs::remove_dir_all(directory).unwrap();
    }

    #[test]
    fn cancellation_before_start_is_respected() {
        let directory = test_directory();
        let source = directory.join("source.bin");
        let destination = directory.join("destination.bin");

        fs::write(&source, b"content").unwrap();

        let options = TransferOptions::default();
        options.cancel();

        let result = transfer_file(&source, &destination, options, |_| {});

        assert!(matches!(result, Err(TransferError::Cancelled)));
        assert!(!destination.exists());

        fs::remove_dir_all(directory).unwrap();
    }

    #[test]
    fn empty_file_is_supported() {
        let directory = test_directory();
        let source = directory.join("empty.bin");
        let destination = directory.join("copy.bin");

        fs::write(&source, []).unwrap();

        let report =
            transfer_file(&source, &destination, TransferOptions::default(), |_| {}).unwrap();

        assert_eq!(report.bytes_transferred, 0);
        assert_eq!(fs::read(&destination).unwrap(), Vec::<u8>::new());

        fs::remove_dir_all(directory).unwrap();
    }

    #[test]
    fn checksum_is_deterministic() {
        assert_eq!(checksum_bytes(b"Droply"), checksum_bytes(b"Droply"));

        assert_ne!(checksum_bytes(b"Droply"), checksum_bytes(b"droply"));
    }

    #[test]
    fn progress_fraction_is_bounded() {
        let progress = TransferProgress {
            transferred: 50,
            total: 100,
        };

        assert_eq!(progress.fraction(), 0.5);
    }
}
