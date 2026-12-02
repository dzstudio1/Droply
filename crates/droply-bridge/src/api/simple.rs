use std::collections::VecDeque;
use std::net::{IpAddr, SocketAddr, TcpListener};
use std::path::PathBuf;
use std::sync::{
    atomic::{AtomicBool, AtomicUsize, Ordering},
    Arc, Mutex, OnceLock,
};
use std::thread::{self, JoinHandle};
use std::time::Duration;

use droply_discovery::{DeviceInfo, DiscoveryService};
use droply_security::{fingerprint, generate_secret, PairingVault};
use droply_transfer::{network, transfer_file, TransferOptions};
use keyring::Entry;

const KEYRING_SERVICE: &str = "com.droply.app";
const PAIRING_ENTRY: &str = "paired-devices-v1";
const IDENTITY_ENTRY: &str = "device-id-v1";
const MAX_RECENT_TRANSFERS: usize = 50;
const MAX_ACTIVE_RECEIVERS: usize = 2;

static PAIRING_VAULT: OnceLock<Arc<Mutex<PairingVault>>> = OnceLock::new();
static PAIRING_LOAD_ERROR: OnceLock<Option<String>> = OnceLock::new();
static RECEIVER_STATE: OnceLock<Mutex<Option<ReceiverHandle>>> = OnceLock::new();
static RECENT_TRANSFERS: OnceLock<Mutex<VecDeque<String>>> = OnceLock::new();

struct ReceiverHandle {
    port: u16,
    destination: PathBuf,
    local_device_id: String,
    stop: Arc<AtomicBool>,
    thread: Option<JoinHandle<()>>,
}

struct ActiveReceiveGuard(Arc<AtomicUsize>);

impl Drop for ActiveReceiveGuard {
    fn drop(&mut self) {
        self.0.fetch_sub(1, Ordering::AcqRel);
    }
}

fn recent_transfers() -> &'static Mutex<VecDeque<String>> {
    RECENT_TRANSFERS.get_or_init(|| Mutex::new(VecDeque::new()))
}

fn push_recent_transfer(record: String) {
    if let Ok(mut records) = recent_transfers().lock() {
        records.push_front(record);
        while records.len() > MAX_RECENT_TRANSFERS {
            records.pop_back();
        }
    }
}

fn pairing_vault() -> &'static Arc<Mutex<PairingVault>> {
    PAIRING_VAULT.get_or_init(|| {
        let mut vault = PairingVault::default();
        let mut load_error = None;

        match Entry::new(KEYRING_SERVICE, PAIRING_ENTRY) {
            Ok(entry) => match entry.get_password() {
                Ok(json) => {
                    if let Err(error) = vault.restore_secure_json(&json) {
                        load_error = Some(format!(
                            "O cofre de dispositivos confiáveis contém dados inválidos: {error}"
                        ));
                    }
                }
                Err(keyring::Error::NoEntry) => {}
                Err(error) => {
                    load_error = Some(format!(
                        "Não foi possível abrir o cofre de dispositivos confiáveis: {error}"
                    ));
                }
            },
            Err(error) => {
                load_error = Some(format!(
                    "O armazenamento seguro do sistema está indisponível: {error}"
                ));
            }
        }

        let _ = PAIRING_LOAD_ERROR.set(load_error);
        Arc::new(Mutex::new(vault))
    })
}

fn lock_pairing_vault() -> Result<std::sync::MutexGuard<'static, PairingVault>, String> {
    let vault = pairing_vault();
    if let Some(error) = PAIRING_LOAD_ERROR.get().and_then(|error| error.as_ref()) {
        return Err(error.clone());
    }
    vault
        .lock()
        .map_err(|_| "O registro de pareamento ficou indisponível".to_owned())
}

fn persist_pairing_vault(vault: &PairingVault) -> Result<(), String> {
    let json = vault
        .export_secure_json()
        .map_err(|error| error.to_string())?;
    let entry = Entry::new(KEYRING_SERVICE, PAIRING_ENTRY)
        .map_err(|error| format!("Cofre seguro do sistema indisponível: {error}"))?;
    entry
        .set_password(&json)
        .map_err(|error| format!("Não foi possível salvar os dispositivos confiáveis: {error}"))
}

/// Retorna um identificador estável, guardado no cofre nativo do sistema operacional.
pub fn get_or_create_device_id() -> Result<String, String> {
    let entry = Entry::new(KEYRING_SERVICE, IDENTITY_ENTRY)
        .map_err(|error| format!("O cofre seguro do sistema não está disponível: {error}"))?;

    match entry.get_password() {
        Ok(device_id) => {
            if device_id.len() == 64 && device_id.bytes().all(|byte| byte.is_ascii_hexdigit()) {
                Ok(device_id)
            } else {
                Err(
                    "A identidade salva do dispositivo está inválida; não foi sobrescrita"
                        .to_owned(),
                )
            }
        }
        Err(keyring::Error::NoEntry) => {
            let device_id = fingerprint(&generate_secret());
            entry.set_password(&device_id).map_err(|error| {
                format!("Não foi possível salvar a identidade do dispositivo: {error}")
            })?;
            Ok(device_id)
        }
        Err(error) => Err(format!(
            "Não foi possível acessar a identidade protegida: {error}"
        )),
    }
}

pub fn transfer_local_file(
    source_path: String,
    destination_path: String,
) -> Result<String, String> {
    let report = transfer_file(
        &source_path,
        &destination_path,
        TransferOptions::default(),
        |_| {},
    )
    .map_err(|error| error.to_string())?;

    Ok(format!(
        "Transferência local concluída: {} bytes; checksum FNV-1a: {:016x}",
        report.bytes_transferred, report.checksum
    ))
}

/// Busca pares enquanto anuncia este dispositivo em intervalos regulares.
/// O retorno usa campos delimitados por pipe: id|nome|porta|ip.
pub fn discover_devices(
    device_id: String,
    device_name: String,
    transfer_port: u16,
    timeout_ms: u64,
) -> Result<Vec<String>, String> {
    let local = DeviceInfo::new(device_id, device_name, transfer_port);
    let service = DiscoveryService::bind_default().map_err(|error| error.to_string())?;
    let duration = Duration::from_millis(timeout_ms.clamp(250, 30_000));

    let devices = service
        .discover_with_announcement(&local, duration)
        .map_err(|error| error.to_string())?;

    Ok(devices
        .into_iter()
        .map(|device| {
            format!(
                "{}|{}|{}|{}",
                device.info.device_id,
                device.info.device_name,
                device.info.transfer_port,
                format_ip(device.address.ip())
            )
        })
        .collect())
}

fn format_ip(address: IpAddr) -> String {
    address.to_string()
}

pub fn device_fingerprint(data: Vec<u8>) -> String {
    droply_security::fingerprint(&data)
}

pub fn encode_device_announcement(
    device_id: String,
    device_name: String,
    transfer_port: u16,
) -> Result<Vec<u8>, String> {
    let info = DeviceInfo::new(device_id, device_name, transfer_port);
    droply_discovery::encode_announcement(&info).map_err(|error| error.to_string())
}

/// Inicia um pareamento X25519. Retorna [session_id, offer_json].
pub fn start_pairing_session(
    device_id: String,
    device_name: String,
) -> Result<Vec<String>, String> {
    lock_pairing_vault()?
        .start(device_id, device_name)
        .map_err(|error| error.to_string())
}

/// Valida a oferta do outro dispositivo e retorna
/// [id, nome, código_SAS_de_6_dígitos, fingerprint].
pub fn prepare_pairing_session(
    session_id: String,
    peer_offer_json: String,
) -> Result<Vec<String>, String> {
    let preview = lock_pairing_vault()?
        .prepare(&session_id, &peer_offer_json)
        .map_err(|error| error.to_string())?;

    Ok(vec![
        preview.peer_device_id,
        preview.peer_device_name,
        preview.verification_code,
        preview.fingerprint,
    ])
}

/// Confirma o SAS e grava a chave no cofre protegido do sistema operacional.
pub fn confirm_pairing_session(
    session_id: String,
    displayed_code: String,
) -> Result<String, String> {
    let mut vault = lock_pairing_vault()?;
    let previous = vault
        .export_secure_json()
        .map_err(|error| error.to_string())?;
    let result = vault
        .confirm(&session_id, &displayed_code)
        .map_err(|error| error.to_string())?;

    if let Err(error) = persist_pairing_vault(&vault) {
        let _ = vault.restore_secure_json(&previous);
        return Err(error);
    }

    Ok(result)
}

/// Lista metadados dos pares. As chaves permanecem no núcleo Rust e no cofre do SO.
pub fn list_paired_devices() -> Result<Vec<String>, String> {
    Ok(lock_pairing_vault()?.list_paired())
}

/// Revoga um dispositivo e persiste a remoção no cofre seguro do sistema.
pub fn revoke_paired_device(peer_device_id: String) -> Result<bool, String> {
    let mut vault = lock_pairing_vault()?;
    let previous = vault
        .export_secure_json()
        .map_err(|error| error.to_string())?;
    if !vault.remove_paired(&peer_device_id) {
        return Ok(false);
    }

    if let Err(error) = persist_pairing_vault(&vault) {
        let _ = vault.restore_secure_json(&previous);
        return Err(error);
    }
    Ok(true)
}

/// Envia arquivo para um dispositivo confiável. O destinatário deve estar ouvindo na porta 45822.
pub fn send_file_to_device(
    address: String,
    port: u16,
    local_device_id: String,
    peer_device_id: String,
    source_path: String,
) -> Result<String, String> {
    if port == 0 {
        return Err("Porta de transferência inválida".to_owned());
    }
    let ip: IpAddr = address
        .parse()
        .map_err(|_| "Endereço IP do dispositivo inválido".to_owned())?;
    let socket = SocketAddr::new(ip, port);
    let key = lock_pairing_vault()?
        .session_key_for_peer(&peer_device_id)
        .ok_or_else(|| "Este dispositivo ainda não foi pareado neste aparelho".to_owned())?;

    let report = network::send_file_tcp(
        socket,
        std::path::Path::new(&source_path),
        &local_device_id,
        &peer_device_id,
        &key,
    )?;

    push_recent_transfer(format!(
        "{}|{}|{}|{}",
        report.peer_device_id, report.file_name, report.bytes_transferred, report.sha256
    ));

    Ok(format!(
        "{}|{}|{}|{}",
        report.peer_device_id, report.file_name, report.bytes_transferred, report.sha256
    ))
}

/// Inicia o servidor TCP para receber arquivos de dispositivos pareados.
pub fn start_receiver(
    port: u16,
    local_device_id: String,
    destination_directory: String,
) -> Result<String, String> {
    if port == 0 {
        return Err("Porta de recebimento inválida".to_owned());
    }
    if local_device_id.trim().is_empty() || local_device_id.len() > 64 {
        return Err("Identidade local inválida".to_owned());
    }

    let destination = std::path::PathBuf::from(destination_directory);
    std::fs::create_dir_all(&destination).map_err(|error| error.to_string())?;
    let destination = std::fs::canonicalize(&destination).map_err(|error| error.to_string())?;

    let state = RECEIVER_STATE.get_or_init(|| Mutex::new(None));
    let mut current = state
        .lock()
        .map_err(|_| "Estado do servidor de recebimento indisponível".to_owned())?;

    if let Some(existing) = current.as_ref() {
        if existing.port == port
            && existing.destination == destination
            && existing.local_device_id == local_device_id
            && !existing.stop.load(Ordering::Relaxed)
        {
            return Ok(format!("Ouvindo na porta TCP {port}"));
        }
    }

    stop_receiver_locked(&mut current)?;

    let listener = TcpListener::bind(("0.0.0.0", port))
        .map_err(|error| format!("Não foi possível abrir a porta TCP {port}: {error}"))?;
    listener
        .set_nonblocking(true)
        .map_err(|error| error.to_string())?;

    let actual_port = listener
        .local_addr()
        .map_err(|error| error.to_string())?
        .port();
    let stop = Arc::new(AtomicBool::new(false));
    let thread_stop = Arc::clone(&stop);
    let thread_destination = destination.clone();
    let thread_local_id = local_device_id.clone();
    let vault = Arc::clone(pairing_vault());
    let active_receivers = Arc::new(AtomicUsize::new(0));

    let worker = thread::Builder::new()
        .name("droply-tcp-receiver".to_owned())
        .spawn(move || {
            while !thread_stop.load(Ordering::Relaxed) {
                match listener.accept() {
                    Ok((stream, _remote)) => {
                        let active_count = active_receivers.fetch_add(1, Ordering::AcqRel);
                        if active_count >= MAX_ACTIVE_RECEIVERS {
                            active_receivers.fetch_sub(1, Ordering::AcqRel);
                            drop(stream);
                            continue;
                        }

                        let active_for_worker = Arc::clone(&active_receivers);
                        let destination = thread_destination.clone();
                        let local_id = thread_local_id.clone();
                        let vault = Arc::clone(&vault);

                        let spawn_result = thread::Builder::new()
                            .name("droply-transfer-receive".to_owned())
                            .spawn(move || {
                                let _active_guard = ActiveReceiveGuard(active_for_worker);
                                let report = network::receive_file_tcp(
                                    stream,
                                    &local_id,
                                    &destination,
                                    |peer_id| {
                                        vault
                                            .lock()
                                            .ok()
                                            .and_then(|vault| vault.session_key_for_peer(peer_id))
                                    },
                                );

                                if let Ok(report) = report {
                                    push_recent_transfer(format!(
                                        "{}|{}|{}|{}",
                                        report.peer_device_id,
                                        report.file_name,
                                        report.bytes_transferred,
                                        report.sha256
                                    ));
                                }
                            });

                        if spawn_result.is_err() {
                            active_receivers.fetch_sub(1, Ordering::AcqRel);
                        }
                    }
                    Err(error) if error.kind() == std::io::ErrorKind::WouldBlock => {
                        thread::sleep(Duration::from_millis(100));
                    }
                    Err(_) => {
                        thread::sleep(Duration::from_millis(250));
                    }
                }
            }
        })
        .map_err(|error| error.to_string())?;

    *current = Some(ReceiverHandle {
        port: actual_port,
        destination,
        local_device_id,
        stop,
        thread: Some(worker),
    });

    Ok(format!("Ouvindo na porta TCP {actual_port}"))
}

fn stop_receiver_locked(current: &mut Option<ReceiverHandle>) -> Result<(), String> {
    if let Some(mut receiver) = current.take() {
        receiver.stop.store(true, Ordering::Relaxed);
        if let Some(worker) = receiver.thread.take() {
            worker
                .join()
                .map_err(|_| "O servidor de recebimento encerrou com erro".to_owned())?;
        }
    }
    Ok(())
}

pub fn stop_receiver() -> Result<(), String> {
    let state = RECEIVER_STATE.get_or_init(|| Mutex::new(None));
    let mut current = state
        .lock()
        .map_err(|_| "Estado do servidor de recebimento indisponível".to_owned())?;
    stop_receiver_locked(&mut current)?;
    Ok(())
}

pub fn receiver_status() -> String {
    let Some(state) = RECEIVER_STATE.get() else {
        return "stopped".to_owned();
    };
    let Ok(current) = state.lock() else {
        return "error".to_owned();
    };
    current.as_ref().map_or_else(
        || "stopped".to_owned(),
        |receiver| {
            format!(
                "running|{}|{}",
                receiver.port,
                receiver.destination.display()
            )
        },
    )
}

pub fn list_recent_transfers() -> Vec<String> {
    recent_transfers()
        .lock()
        .map(|records| records.iter().cloned().collect())
        .unwrap_or_default()
}

pub fn clear_recent_transfers() -> Result<(), String> {
    recent_transfers()
        .lock()
        .map_err(|_| "Histórico indisponível".to_owned())?
        .clear();
    Ok(())
}
