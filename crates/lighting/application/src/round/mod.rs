use std::collections::BTreeMap;
use std::collections::BTreeSet;

use crate::finding::Finding;

#[derive(Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub(crate) struct Round<'round> {
    pub(crate) maybe_pending: Option<&'round BTreeSet<usize>>,
    pub(crate) controller_names: &'round mut BTreeMap<usize, String>,
    pub(crate) findings: &'round mut Vec<Finding>,
    pub(crate) attempt: usize,
}
