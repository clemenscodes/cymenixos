use core::fmt;
use std::fs;
use std::io;
use std::net::Ipv4Addr;

use transition_application::port::broadcast_source;

const ROUTE_TABLE: &str = "/proc/net/route";
const INTERFACE_DIRECTORY: &str = "/sys/class/net";
const ROUTE_UP: u32 = 0x1;
const ROUTE_GATEWAY: u32 = 0x2;
const INTERFACE_UP: u32 = 0x1;
const INTERFACE_BROADCAST: u32 = 0x2;
const HOST_MASK: u32 = u32::MAX;

#[derive(Debug)]
pub struct Error {
    path: String,
    cause: io::Error,
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "{}: {}", self.path, self.cause)
    }
}

impl core::error::Error for Error {}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct BroadcastSource;

impl From<()> for BroadcastSource {
    fn from((): ()) -> Self {
        Self
    }
}

#[derive(Clone, Debug, PartialEq, Eq)]
struct AttachedNetwork {
    interface: String,
    broadcast: Ipv4Addr,
}

fn hexadecimal_number(text: &str) -> Option<u32> {
    u32::from_str_radix(text, 16).ok()
}

fn attached_network(line: &str) -> Option<AttachedNetwork> {
    let fields: Vec<&str> = line.split_whitespace().collect();
    let [interface, destination, _gateway, flags, _, _, _, mask, ..] = fields.as_slice() else {
        return None;
    };
    let destination = hexadecimal_number(destination)?;
    let flags = hexadecimal_number(flags)?;
    let mask = hexadecimal_number(mask)?;
    let attachment = flags & ROUTE_UP != 0 && flags & ROUTE_GATEWAY == 0;
    if !attachment || mask == 0 || mask == HOST_MASK {
        return None;
    }
    let broadcast = Ipv4Addr::from((destination | !mask).to_le_bytes());
    Some(AttachedNetwork {
        interface: (*interface).to_owned(),
        broadcast,
    })
}

fn attached_networks(route_table: &str) -> Vec<AttachedNetwork> {
    route_table
        .lines()
        .skip(1)
        .filter_map(attached_network)
        .collect()
}

fn broadcast_interface(flags: &str) -> bool {
    let trimmed = flags.trim().trim_start_matches("0x");
    hexadecimal_number(trimmed)
        .is_some_and(|flags| flags & INTERFACE_UP != 0 && flags & INTERFACE_BROADCAST != 0)
}

fn try_read(path: &str) -> Result<String, Error> {
    fs::read_to_string(path).map_err(|cause| Error {
        path: path.to_owned(),
        cause,
    })
}

impl broadcast_source::BroadcastSource for BroadcastSource {
    type Error = Error;

    fn try_read_broadcasts(&self) -> Result<Vec<String>, Self::Error> {
        let route_table = try_read(ROUTE_TABLE)?;
        let mut broadcasts = Vec::new();
        for network in attached_networks(&route_table) {
            let flags = try_read(&format!(
                "{INTERFACE_DIRECTORY}/{}/flags",
                network.interface
            ))?;
            let broadcast = network.broadcast.to_string();
            if broadcast_interface(&flags) && !broadcasts.contains(&broadcast) {
                broadcasts.push(broadcast);
            }
        }
        Ok(broadcasts)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const ROUTE_TABLE_TEXT: &str = "\
Iface\tDestination\tGateway \tFlags\tRefCnt\tUse\tMetric\tMask\t\tMTU\tWindow\tIRTT
eno1\t00000000\t01B2A8C0\t0003\t0\t0\t100\t00000000\t0\t0\t0
eno1\t00B2A8C0\t00000000\t0001\t0\t0\t100\t00FFFFFF\t0\t0\t0
wg-admin\t0000640A\t00000000\t0001\t0\t0\t0\t00FFFFFF\t0\t0\t0
tunnel\t6823A00A\t00000000\t0005\t0\t0\t0\tFFFFFFFF\t0\t0\t0
";

    #[test]
    fn an_attached_network_yields_its_broadcast_and_a_route_through_a_gateway_none() {
        let networks = attached_networks(ROUTE_TABLE_TEXT);

        let pairs: Vec<(String, String)> = networks
            .into_iter()
            .map(|network| (network.interface, network.broadcast.to_string()))
            .collect();
        assert_eq!(
            pairs,
            [
                ("eno1".to_owned(), "192.168.178.255".to_owned()),
                ("wg-admin".to_owned(), "10.100.0.255".to_owned()),
            ]
        );
    }

    #[test]
    fn only_an_interface_that_is_up_and_broadcasts_counts() {
        assert!(broadcast_interface("0x1003\n"));
        assert!(!broadcast_interface("0x90\n"));
        assert!(!broadcast_interface("0x1002\n"));
    }
}
