use std::cell::RefCell;
use std::rc::Rc;

use lighting_core_lighting::server_address::ServerAddress;

use crate::fixture::error::Error;
use crate::fixture::lighting_connection::LightingConnection;
use crate::fixture::reachability::Reachability;
use crate::fixture::server_record::ServerRecord;
use crate::port::lighting_server;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub struct LightingServer {
    pub reachability: Reachability,
    pub record: Rc<RefCell<ServerRecord>>,
}

impl lighting_server::LightingServer for LightingServer {
    type Error = Error;
    type Connection = LightingConnection;

    fn try_connect(&self, _address: &ServerAddress) -> Result<Self::Connection, Self::Error> {
        match self.reachability {
            Reachability::Reachable => Ok(LightingConnection {
                record: Rc::clone(&self.record),
            }),
            Reachability::Unreachable => Err(Error::Unreachability),
        }
    }
}
