pub mod parts;

use std::io::ErrorKind;
use std::io::Read;

use crate::Error;
use crate::reader::Reader;
use crate::writer::Writer;
use parts::PacketParts;

const SIGNATURE: [u8; 4] = *b"ORGB";
const HEADER_LENGTH: usize = 16;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct Packet {
    device_index: u32,
    code: u32,
    payload: Vec<u8>,
}

impl From<PacketParts> for Packet {
    fn from(parts: PacketParts) -> Self {
        let PacketParts {
            device_index,
            code,
            payload,
        } = parts;
        Self {
            device_index,
            code,
            payload,
        }
    }
}

impl Packet {
    pub fn code(&self) -> u32 {
        self.code
    }

    pub fn payload(&self) -> &[u8] {
        &self.payload
    }

    pub fn try_bytes(&self) -> Result<Vec<u8>, Error> {
        let size = u32::try_from(self.payload.len()).map_err(|_| Error::Magnitude {
            subject: "request size".to_owned(),
        })?;
        let mut writer = Writer::from(());
        writer.push_bytes(&SIGNATURE);
        writer.push_u32(self.device_index);
        writer.push_u32(self.code);
        writer.push_u32(size);
        writer.push_bytes(&self.payload);
        Ok(writer.bytes().to_vec())
    }

    pub fn try_receive(source: &mut impl Read) -> Result<Self, Error> {
        let reception_error = |error: std::io::Error| match error.kind() {
            ErrorKind::WouldBlock | ErrorKind::TimedOut => Error::Silence,
            _ => Error::Reception {
                description: error.to_string(),
            },
        };
        let mut header = [0; HEADER_LENGTH];
        source.read_exact(&mut header).map_err(reception_error)?;
        let mut reader = Reader::from(&header[..]);
        let signature = reader.try_take_array::<4>()?;
        if signature != SIGNATURE {
            return Err(Error::Signature);
        }
        let device_index = reader.try_u32()?;
        let code = reader.try_u32()?;
        let size = reader.try_u32()?;
        let length = usize::try_from(size).map_err(|_| Error::Magnitude {
            subject: "response size".to_owned(),
        })?;
        let mut payload = vec![0; length];
        source.read_exact(&mut payload).map_err(reception_error)?;
        Ok(Self {
            device_index,
            code,
            payload,
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_packet_is_its_header_of_sixteen_bytes_before_its_payload() -> Result<(), Error> {
        let packet = Packet::from(PacketParts {
            device_index: 2,
            code: 1000,
            payload: vec![7, 8],
        });

        let bytes = packet.try_bytes()?;

        let expectation = vec![
            b'O', b'R', b'G', b'B', 2, 0, 0, 0, 232, 3, 0, 0, 2, 0, 0, 0, 7, 8,
        ];
        assert_eq!(bytes, expectation);
        Ok(())
    }

    #[test]
    fn a_received_packet_reads_its_payload_by_the_size_of_its_header() -> Result<(), Error> {
        let bytes = vec![
            b'O', b'R', b'G', b'B', 0, 0, 0, 0, 40, 0, 0, 0, 4, 0, 0, 0, 5, 0, 0, 0,
        ];

        let packet = Packet::try_receive(&mut &bytes[..])?;

        let expectation = Packet::from(PacketParts {
            device_index: 0,
            code: 40,
            payload: vec![5, 0, 0, 0],
        });
        assert_eq!(packet, expectation);
        Ok(())
    }

    #[test]
    fn a_response_without_the_signature_is_refused() {
        let bytes = [0; 16];

        let outcome = Packet::try_receive(&mut &bytes[..]);

        assert_eq!(outcome, Err(Error::Signature));
    }
}
