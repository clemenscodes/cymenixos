use lighting_core_lighting::server_address::ServerAddress;
use lighting_core_lighting::server_address::parts::ServerAddressParts;
use serde::Deserialize;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct ServerDocument {
    host: String,
    port: u16,
}

impl From<ServerDocument> for ServerAddress {
    fn from(document: ServerDocument) -> Self {
        let ServerDocument { host, port } = document;
        Self::from(ServerAddressParts { host, port })
    }
}
