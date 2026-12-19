use std::collections::BTreeSet;

use crate::composition::Composition;

pub(crate) struct PackageMaterializationParts<'ports, C: Composition> {
    pub file_system: &'ports C::FileSystem,
    pub package_store: &'ports C::PackageStore,
    pub hash_function: &'ports C::HashFunction,
    pub activity_log: &'ports C::ActivityLog,
    pub tree_sources: &'ports BTreeSet<String>,
}
