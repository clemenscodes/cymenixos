use std::cell::RefCell;
use std::rc::Rc;

use crate::fixture::reachability::Reachability;
use crate::fixture::server_record::ServerRecord;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub struct LightingServerParts {
    pub reachability: Reachability,
    pub record: Rc<RefCell<ServerRecord>>,
}
