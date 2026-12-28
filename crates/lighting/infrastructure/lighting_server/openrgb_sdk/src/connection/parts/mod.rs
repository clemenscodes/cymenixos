use std::net::TcpStream;

#[derive(Debug)]
pub struct ConnectionParts {
    pub stream: TcpStream,
    pub version: u32,
}
