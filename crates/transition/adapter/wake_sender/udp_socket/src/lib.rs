use core::fmt;
use std::io;
use std::net::UdpSocket;

use transition_application::port::wake_sender;

const LOCAL_ADDRESS: &str = "0.0.0.0:0";

#[derive(Debug)]
pub struct Error {
    target: String,
    cause: io::Error,
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "{}: {}", self.target, self.cause)
    }
}

impl core::error::Error for Error {}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct WakeSender;

impl From<()> for WakeSender {
    fn from((): ()) -> Self {
        Self
    }
}

impl wake_sender::WakeSender for WakeSender {
    type Error = Error;

    fn try_send_packet(&self, packet: &[u8], target: &str) -> Result<(), Self::Error> {
        let socket_error = |cause: io::Error| Error {
            target: target.to_owned(),
            cause,
        };
        let socket = UdpSocket::bind(LOCAL_ADDRESS).map_err(socket_error)?;
        socket.set_broadcast(true).map_err(socket_error)?;
        socket.send_to(packet, target).map_err(socket_error)?;
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::time::Duration;
    use wake_sender::WakeSender as _;

    #[test]
    fn a_packet_reaches_the_socket_of_its_target() -> Result<(), Box<dyn core::error::Error>> {
        let receiver = UdpSocket::bind("127.0.0.1:0")?;
        receiver.set_read_timeout(Some(Duration::from_secs(2)))?;
        let target = receiver.local_addr()?.to_string();

        WakeSender.try_send_packet(b"wake", &target)?;

        let mut buffer = [0; 16];
        let (length, _) = receiver.recv_from(&mut buffer)?;
        assert_eq!(&buffer[..length], b"wake");
        Ok(())
    }
}
