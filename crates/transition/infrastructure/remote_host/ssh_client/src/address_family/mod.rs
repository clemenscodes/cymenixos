use std::net::IpAddr;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum AddressFamily {
    Any,
    Version4,
    Version6,
}

impl From<&str> for AddressFamily {
    fn from(value: &str) -> Self {
        match value {
            "inet" => Self::Version4,
            "inet6" => Self::Version6,
            _ => Self::Any,
        }
    }
}

impl AddressFamily {
    #[must_use]
    pub const fn admission(self, address: &IpAddr) -> bool {
        match self {
            Self::Any => true,
            Self::Version4 => address.is_ipv4(),
            Self::Version6 => address.is_ipv6(),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_family_admits_only_the_addresses_of_its_version() {
        let version_4: IpAddr = [192, 168, 178, 250].into();
        let version_6: IpAddr = [0xfe80, 0, 0, 0, 0, 0, 0, 1].into();
        let admissions: Vec<[bool; 2]> = ["any", "inet", "inet6"]
            .into_iter()
            .map(AddressFamily::from)
            .map(|family| [family.admission(&version_4), family.admission(&version_6)])
            .collect();

        assert_eq!(admissions, vec![[true, true], [true, false], [false, true]]);
    }
}
