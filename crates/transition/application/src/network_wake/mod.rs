pub mod parts;

use crate::Error;
use crate::composition::Composition;
use crate::port::wake_sender::WakeSender;
use parts::NetworkWakeParts;

const WAKE_PORT: u16 = 9;
const ADDRESS_LENGTH: usize = 6;
const ADDRESS_REPETITIONS: usize = 16;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct WakeRequest {
    pub hardware_address: String,
    pub broadcast: String,
}

pub struct NetworkWake<C: Composition> {
    wake_sender: C::WakeSender,
}

impl<C: Composition> From<NetworkWakeParts<C>> for NetworkWake<C> {
    fn from(parts: NetworkWakeParts<C>) -> Self {
        let NetworkWakeParts { wake_sender } = parts;
        Self { wake_sender }
    }
}

fn wake_error(hardware_address: &str, description: &impl ToString) -> Error {
    let description = description.to_string();
    Error::Wake {
        description: format!("{hardware_address}: {description}"),
    }
}

fn try_parse_address(hardware_address: &str) -> Result<Vec<u8>, Error> {
    let bytes: Vec<u8> = hardware_address
        .split(':')
        .map(|part| {
            if part.len() == 2 {
                u8::from_str_radix(part, 16).ok()
            } else {
                None
            }
        })
        .collect::<Option<Vec<u8>>>()
        .ok_or_else(|| wake_error(hardware_address, &"no six bytes in hexadecimal"))?;
    if bytes.len() != ADDRESS_LENGTH {
        return Err(wake_error(hardware_address, &"no six bytes in hexadecimal"));
    }
    Ok(bytes)
}

fn magic_packet(address: &[u8]) -> Vec<u8> {
    let mut packet = vec![0xff; ADDRESS_LENGTH];
    for _ in 0..ADDRESS_REPETITIONS {
        packet.extend_from_slice(address);
    }
    packet
}

impl<C: Composition> NetworkWake<C> {
    pub fn try_wake(&self, request: &WakeRequest) -> Result<(), Error> {
        let address = try_parse_address(&request.hardware_address)?;
        let packet = magic_packet(&address);
        let target = format!("{}:{WAKE_PORT}", request.broadcast);
        self.wake_sender
            .try_send_packet(&packet, &target)
            .map_err(|error| wake_error(&request.hardware_address, &error))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::wake_sender::WakeSenderFixture;

    fn wake_factory() -> NetworkWake<CompositionFixture> {
        NetworkWake::from(NetworkWakeParts {
            wake_sender: WakeSenderFixture::default(),
        })
    }

    fn request_factory(hardware_address: &str) -> WakeRequest {
        WakeRequest {
            hardware_address: hardware_address.to_owned(),
            broadcast: "192.0.2.255".to_owned(),
        }
    }

    #[test]
    fn a_wake_sends_six_bytes_of_ff_and_the_address_sixteen_times_to_port_9() {
        let wake = wake_factory();

        let outcome = wake.try_wake(&request_factory("52:54:00:12:34:AB"));

        assert_eq!(outcome, Ok(()));
        let packets = wake.wake_sender.packets();
        assert_eq!(packets.len(), 1);
        let (packet, target) = &packets[0];
        assert_eq!(target, "192.0.2.255:9");
        assert_eq!(packet.len(), 102);
        assert_eq!(&packet[..6], &[0xff; 6]);
        assert!(
            packet[6..]
                .chunks(6)
                .all(|chunk| chunk == [0x52, 0x54, 0x00, 0x12, 0x34, 0xab])
        );
    }

    #[test]
    fn an_address_of_other_than_six_bytes_in_hexadecimal_sends_nothing() {
        let wake = wake_factory();

        for address in ["52:54:00:12:34", "52:54:00:12:34:zz", "525400123456"] {
            let outcome = wake.try_wake(&request_factory(address));

            assert!(outcome.is_err(), "{address}");
        }
        assert_eq!(wake.wake_sender.packets(), Vec::new());
    }
}
