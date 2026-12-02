// Droply - Fase 06: descoberta ativa de dispositivos na rede local.
// Cada cliente anuncia sua presenca enquanto escuta os anuncios dos pares.

use std::io;
use std::net::{SocketAddr, UdpSocket};
use std::time::{Duration, Instant};

pub const DISCOVERY_PORT: u16 = 45821;
pub const DISCOVERY_VERSION: u8 = 1;
const MAGIC: &[u8; 4] = b"DPLY";
const MAX_DEVICE_ID: usize = 64;
const MAX_DEVICE_NAME: usize = 128;
const MAX_PACKET_SIZE: usize = 512;
const ANNOUNCE_INTERVAL: Duration = Duration::from_millis(500);
const RECEIVE_INTERVAL: Duration = Duration::from_millis(100);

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

    fn validate(&self) -> io::Result<()> {
        let id = self.device_id.as_bytes();
        let name = self.device_name.as_bytes();

        if id.is_empty()
            || id.len() > MAX_DEVICE_ID
            || self.device_id.contains('|')
            || self.device_id.chars().any(char::is_control)
        {
            return Err(invalid_data("Invalid device ID"));
        }

        if name.is_empty()
            || name.len() > MAX_DEVICE_NAME
            || self.device_name.contains('|')
            || self.device_name.chars().any(char::is_control)
        {
            return Err(invalid_data("Invalid device name"));
        }

        if self.transfer_port == 0 {
            return Err(invalid_data("Invalid transfer port"));
        }

        Ok(())
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DiscoveredDevice {
    pub info: DeviceInfo,
    pub address: SocketAddr,
}

fn invalid_data(message: &str) -> io::Error {
    io::Error::new(io::ErrorKind::InvalidData, message)
}

pub fn encode_announcement(info: &DeviceInfo) -> io::Result<Vec<u8>> {
    info.validate()?;

    let id = info.device_id.as_bytes();
    let name = info.device_name.as_bytes();
    let mut packet = Vec::with_capacity(10 + id.len() + name.len());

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

    if id_len == 0
        || id_len > MAX_DEVICE_ID
        || name_len == 0
        || name_len > MAX_DEVICE_NAME
        || transfer_port == 0
        || packet.len() != 10 + id_len + name_len
    {
        return Err(invalid_data("Invalid discovery packet fields"));
    }

    let device_id = std::str::from_utf8(&packet[10..10 + id_len])
        .map_err(|_| invalid_data("Invalid device ID encoding"))?
        .to_owned();
    let device_name = std::str::from_utf8(&packet[10 + id_len..])
        .map_err(|_| invalid_data("Invalid device name encoding"))?
        .to_owned();

    let info = DeviceInfo::new(device_id, device_name, transfer_port);
    info.validate()?;
    Ok(info)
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

    fn receive_from(&self, timeout: Duration) -> io::Result<Option<(DeviceInfo, SocketAddr)>> {
        self.socket
            .set_read_timeout(Some(timeout.max(Duration::from_millis(1))))?;

        let mut buffer = [0u8; MAX_PACKET_SIZE];
        match self.socket.recv_from(&mut buffer) {
            Ok((size, sender)) => {
                decode_announcement(&buffer[..size]).map(|device| Some((device, sender)))
            }
            Err(error)
                if error.kind() == io::ErrorKind::WouldBlock
                    || error.kind() == io::ErrorKind::TimedOut =>
            {
                Ok(None)
            }
            Err(error) => Err(error),
        }
    }

    pub fn receive_once(&self, timeout: Duration) -> io::Result<Option<DeviceInfo>> {
        self.receive_from(timeout)
            .map(|result| result.map(|(device, _)| device))
    }

    pub fn discover_for(&self, duration: Duration) -> io::Result<Vec<DeviceInfo>> {
        let deadline = Instant::now() + duration.min(Duration::from_secs(30));
        let mut devices: Vec<DeviceInfo> = Vec::new();

        while Instant::now() < deadline {
            let remaining = deadline.saturating_duration_since(Instant::now());
            match self.receive_from(remaining.min(RECEIVE_INTERVAL)) {
                Ok(Some((device, _))) => {
                    if !devices
                        .iter()
                        .any(|item| item.device_id == device.device_id)
                    {
                        devices.push(device);
                    }
                }
                Ok(None) => {}
                Err(error) if error.kind() == io::ErrorKind::InvalidData => {}
                Err(error) => return Err(error),
            }
        }

        Ok(devices)
    }

    /// Anuncia este dispositivo repetidamente e recebe os pares no mesmo socket.
    /// O ID local e filtrado para que o proprio anuncio nunca apareca na lista.
    pub fn discover_with_announcement(
        &self,
        local: &DeviceInfo,
        duration: Duration,
    ) -> io::Result<Vec<DiscoveredDevice>> {
        let packet = encode_announcement(local)?;
        let duration = duration.min(Duration::from_secs(30));
        let deadline = Instant::now() + duration;
        let mut next_announcement = Instant::now();
        let mut devices: Vec<DiscoveredDevice> = Vec::new();

        while Instant::now() < deadline {
            let now = Instant::now();
            if now >= next_announcement {
                self.socket.send_to(&packet, self.broadcast_addr)?;
                next_announcement = now + ANNOUNCE_INTERVAL;
            }

            let remaining = deadline.saturating_duration_since(Instant::now());
            let until_announcement = next_announcement.saturating_duration_since(Instant::now());
            let timeout = remaining
                .min(until_announcement.max(Duration::from_millis(1)))
                .min(RECEIVE_INTERVAL);

            match self.receive_from(timeout) {
                Ok(Some((info, address))) => {
                    if info.device_id == local.device_id {
                        continue;
                    }

                    if let Some(existing) = devices
                        .iter_mut()
                        .find(|item| item.info.device_id == info.device_id)
                    {
                        existing.info = info;
                        existing.address = address;
                    } else {
                        devices.push(DiscoveredDevice { info, address });
                    }
                }
                Ok(None) => {}
                Err(error) if error.kind() == io::ErrorKind::InvalidData => {}
                Err(error) => return Err(error),
            }
        }

        Ok(devices)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::net::{IpAddr, Ipv4Addr};
    use std::thread;

    #[test]
    fn announcement_round_trip() {
        let original = DeviceInfo::new("device-01", "Droply Desktop", 45822);
        let encoded = encode_announcement(&original).unwrap();
        assert_eq!(decode_announcement(&encoded).unwrap(), original);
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
        assert!(encode_announcement(&DeviceInfo::new("device-01", "Desktop", 0)).is_err());
    }

    #[test]
    fn rejects_empty_device_name() {
        assert!(encode_announcement(&DeviceInfo::new("device-01", "", 45822)).is_err());
    }

    #[test]
    fn rejects_delimiter_in_device_name() {
        assert!(encode_announcement(&DeviceInfo::new("device-01", "Desk|top", 45822)).is_err());
    }

    #[test]
    fn rejects_truncated_packet() {
        let mut packet =
            encode_announcement(&DeviceInfo::new("device-01", "Desktop", 45822)).unwrap();
        packet.pop();
        assert!(decode_announcement(&packet).is_err());
    }

    fn loopback_service() -> DiscoveryService {
        let reservation = UdpSocket::bind("127.0.0.1:0").unwrap();
        let address = reservation.local_addr().unwrap();
        drop(reservation);
        DiscoveryService::bind(address, address).unwrap()
    }

    #[test]
    fn active_discovery_announces_and_receives_peer_address() {
        let receiver = loopback_service();
        let receiver_addr = receiver.local_addr().unwrap();
        let peer = DeviceInfo::new("peer-01", "Droply Phone", 45822);
        let peer_packet = encode_announcement(&peer).unwrap();

        let sender = thread::spawn(move || {
            thread::sleep(Duration::from_millis(40));
            let socket = UdpSocket::bind("127.0.0.1:0").unwrap();
            socket.send_to(&peer_packet, receiver_addr).unwrap();
        });

        let local = DeviceInfo::new("local-01", "Droply Desktop", 45822);
        let found = receiver
            .discover_with_announcement(&local, Duration::from_millis(250))
            .unwrap();
        sender.join().unwrap();

        assert_eq!(found.len(), 1);
        assert_eq!(found[0].info, peer);
        assert_eq!(found[0].address.ip(), IpAddr::V4(Ipv4Addr::LOCALHOST));
    }

    #[test]
    fn active_discovery_filters_its_own_device_id() {
        let receiver = loopback_service();
        let receiver_addr = receiver.local_addr().unwrap();
        let local = DeviceInfo::new("same-id", "Droply Desktop", 45822);
        let packet = encode_announcement(&local).unwrap();

        let sender = thread::spawn(move || {
            thread::sleep(Duration::from_millis(40));
            let socket = UdpSocket::bind("127.0.0.1:0").unwrap();
            socket.send_to(&packet, receiver_addr).unwrap();
        });

        let found = receiver
            .discover_with_announcement(&local, Duration::from_millis(150))
            .unwrap();
        sender.join().unwrap();
        assert!(found.is_empty());
    }
}
