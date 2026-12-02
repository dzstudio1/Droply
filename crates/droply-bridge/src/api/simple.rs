use std::time::Duration;

use droply_discovery::{encode_announcement, DeviceInfo, DiscoveryService};

use droply_transfer::{transfer_file, TransferOptions};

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
        "Transferencia local concluida: {} bytes; checksum FNV-1a: {:016x}",
        report.bytes_transferred, report.checksum
    ))
}

pub fn discover_devices(timeout_ms: u64) -> Result<Vec<String>, String> {
    let service = DiscoveryService::bind_default().map_err(|error| error.to_string())?;

    let duration = Duration::from_millis(timeout_ms.min(30000));

    let devices = service
        .discover_for(duration)
        .map_err(|error| error.to_string())?;

    Ok(devices
        .into_iter()
        .map(|device| {
            format!(
                "{}|{}|{}",
                device.device_id, device.device_name, device.transfer_port
            )
        })
        .collect())
}

pub fn generate_device_secret() -> Vec<u8> {
    droply_security::generate_secret().to_vec()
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

    encode_announcement(&info).map_err(|error| error.to_string())
}
