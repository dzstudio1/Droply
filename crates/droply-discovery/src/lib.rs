// Droply - Fase 06: Descoberta de dispositivos na rede local.
// Implementacao baseada em UDP broadcast, sem dependencia externa.

use std::io;
use std::net::{SocketAddr, UdpSocket};
use std::time::{Duration, Instant};

pub const DISCOVERY_PORT: u16 = 45821;
pub const DISCOVERY_VERSION: u8 = 1;
const MAGIC: &[u8; 4] = b"DPLY";
const MAX_DEVICE_ID: usize = 64;
const MAX_DEVICE_NAME: usize = 128;
const MAX_PACKET_SIZE: usize = 512;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DeviceInfo {
    pub device_id: String,
    pub device_name: String,
    pub transfer_port: u16,
}

impl DeviceInfo {
    pub fn new(
        device_id: impl Into<String>,
        device_name: impl Into<String>,
        transfer_port: u16,
    ) -> Self {
        Self {
            device_id: device_id.into(),
            device_name: device_name.into(),
            transfer_port,
        }
    }
}

fn invalid_data(message: &str) -> io::Error {
    io::Error::new(io::ErrorKind::InvalidData, message)
}

pub fn encode_announcement(info: &DeviceInfo) -> io::Result<Vec<u8>> {
    let id = info.device_id.as_bytes();
    let name = info.device_name.as_bytes();

    if id.is_empty() || id.len() > MAX_DEVICE_ID {
        return Err(invalid_data("Invalid device ID length"));
    }

    if name.is_empty() || name.len() > MAX_DEVICE_NAME {
        return Err(invalid_data("Invalid device name length"));
    }

    if info.transfer_port == 0 {
        return Err(invalid_data("Invalid transfer port"));
    }

    let mut packet = Vec::with_capacity(9 + id.len() + name.len());

    packet.extend_from_slice(MAGIC);
    packet.push(DISCOVERY_VERSION);
    packet.extend_from_slice(&info.transfer_port.to_be_bytes());
    packet.push(id.len() as u8);
    packet.extend_from_slice(&(name.len() as u16).to_be_bytes());
    packet.extend_from_slice(id);
    packet.extend_from_slice(name);

    Ok(packet)
}

pub fn decode_announcement(packet: &[u8]) -> io::Result<DeviceInfo> {
    if packet.len() < 10 || packet.len() > MAX_PACKET_SIZE {
        return Err(invalid_data("Invalid discovery packet size"));
    }

    if &packet[0..4] != MAGIC {
        return Err(invalid_data("Invalid discovery packet magic"));
    }

    if packet[4] != DISCOVERY_VERSION {
        return Err(invalid_data("Unsupported discovery protocol version"));
    }

    let transfer_port = u16::from_be_bytes([packet[5], packet[6]]);
    let id_len = packet[7] as usize;
    let name_len = u16::from_be_bytes([packet[8], packet[9]]) as usize;

    if transfer_port == 0
        || id_len == 0
        || id_len > MAX_DEVICE_ID
        || name_len == 0
        || name_len > MAX_DEVICE_NAME
    {
        return Err(invalid_data("Invalid discovery packet fields"));
    }

    let expected_len = 10 + id_len + name_len;

    if packet.len() != expected_len {
        return Err(invalid_data("Discovery packet length mismatch"));
    }

    let id = std::str::from_utf8(&packet[10..10 + id_len])
        .map_err(|_| invalid_data("Invalid device ID encoding"))?;

    let name = std::str::from_utf8(&packet[10 + id_len..])
        .map_err(|_| invalid_data("Invalid device name encoding"))?;

    Ok(DeviceInfo {
        device_id: id.to_owned(),
        device_name: name.to_owned(),
        transfer_port,
    })
}

pub struct DiscoveryService {
    socket: UdpSocket,
    broadcast_addr: SocketAddr,
}

impl DiscoveryService {
    pub fn bind(bind_addr: SocketAddr, broadcast_addr: SocketAddr) -> io::Result<Self> {
        let socket = UdpSocket::bind(bind_addr)?;
        socket.set_broadcast(true)?;

        Ok(Self {
            socket,
            broadcast_addr,
        })
    }

    pub fn bind_default() -> io::Result<Self> {
        let bind_addr = format!("0.0.0.0:{DISCOVERY_PORT}")
            .parse()
            .map_err(|_| invalid_data("Invalid default bind address"))?;

        let broadcast_addr = format!("255.255.255.255:{DISCOVERY_PORT}")
            .parse()
            .map_err(|_| invalid_data("Invalid default broadcast address"))?;

        Self::bind(bind_addr, broadcast_addr)
    }

    pub fn local_addr(&self) -> io::Result<SocketAddr> {
        self.socket.local_addr()
    }

    pub fn announce(&self, info: &DeviceInfo) -> io::Result<usize> {
        let packet = encode_announcement(info)?;
        self.socket.send_to(&packet, self.broadcast_addr)
    }

    pub fn receive_once(&self, timeout: Duration) -> io::Result<Option<DeviceInfo>> {
        self.socket.set_read_timeout(Some(timeout))?;

        let mut buffer = [0u8; MAX_PACKET_SIZE];

        match self.socket.recv_from(&mut buffer) {
            Ok((size, _sender)) => decode_announcement(&buffer[..size]).map(Some),
            Err(error)
                if error.kind() == io::ErrorKind::WouldBlock
                    || error.kind() == io::ErrorKind::TimedOut =>
            {
                Ok(None)
            }
            Err(error) => Err(error),
        }
    }

    pub fn discover_for(&self, duration: Duration) -> io::Result<Vec<DeviceInfo>> {
        let deadline = Instant::now() + duration;
        let mut devices: Vec<DeviceInfo> = Vec::new();

        while Instant::now() < deadline {
            let remaining = deadline.saturating_duration_since(Instant::now());

            match self.receive_once(remaining) {
                Ok(Some(device)) => {
                    if device.device_id != ""
                        && !devices.iter().any(|d| d.device_id == device.device_id)
                    {
                        devices.push(device);
                    }
                }
                Ok(None) => break,
                Err(error) if error.kind() == io::ErrorKind::InvalidData => {
                    continue;
                }
                Err(error) => return Err(error),
            }
        }

        Ok(devices)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn announcement_round_trip() {
        let original = DeviceInfo::new("device-01", "Droply Desktop", 45822);
        let encoded = encode_announcement(&original).unwrap();
        let decoded = decode_announcement(&encoded).unwrap();

        assert_eq!(original, decoded);
    }

    #[test]
    fn rejects_invalid_magic() {
        let mut packet =
            encode_announcement(&DeviceInfo::new("device-01", "Desktop", 45822)).unwrap();

        packet[0] = b'X';

        assert!(decode_announcement(&packet).is_err());
    }

    #[test]
    fn rejects_invalid_port() {
        let info = DeviceInfo::new("device-01", "Desktop", 0);
        assert!(encode_announcement(&info).is_err());
    }

    #[test]
    fn rejects_empty_device_name() {
        let info = DeviceInfo::new("device-01", "", 45822);
        assert!(encode_announcement(&info).is_err());
    }

    #[test]
    fn rejects_truncated_packet() {
        let info = DeviceInfo::new("device-01", "Desktop", 45822);
        let mut packet = encode_announcement(&info).unwrap();
        packet.pop();

        assert!(decode_announcement(&packet).is_err());
    }
}
