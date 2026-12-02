#![forbid(unsafe_code)]

/// Identificador estável de um dispositivo Droply.
#[derive(Debug, Clone, PartialEq, Eq, Hash)]
pub struct DeviceId(pub String);

/// Metadados básicos de um dispositivo.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DeviceInfo {
    pub id: DeviceId,
    pub name: String,
    pub platform: String,
}

impl DeviceInfo {
    pub fn new(
        id: impl Into<String>,
        name: impl Into<String>,
        platform: impl Into<String>,
    ) -> Self {
        Self {
            id: DeviceId(id.into()),
            name: name.into(),
            platform: platform.into(),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn creates_device_info() {
        let device = DeviceInfo::new("device-1", "Desktop", "Windows");
        assert_eq!(device.id.0, "device-1");
        assert_eq!(device.name, "Desktop");
        assert_eq!(device.platform, "Windows");
    }
}
