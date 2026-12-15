use std::collections::BTreeMap;

use transition_core_entry::operation::Operation;

use crate::package_materialization::summary::PackageSummary;

pub(crate) struct SynchronizationOutcome {
    pub package_summary: PackageSummary,
    pub home_operations: BTreeMap<String, Vec<Operation>>,
}
