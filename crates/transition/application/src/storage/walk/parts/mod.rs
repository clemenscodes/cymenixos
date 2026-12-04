use transition_core_storage_declaration::declaration::Declaration;
use transition_core_storage_declaration::serial::Serial;
use transition_core_storage_layer::phase::Phase;

use crate::storage::composition::StorageComposition;
use crate::storage::key_choice::KeyChoice;
use crate::storage::report_mode::ReportMode;
use crate::storage::storage_service::StorageService;

pub(crate) struct WalkParts<'service, C: StorageComposition> {
    pub(crate) service: &'service StorageService<C>,
    pub(crate) declaration: &'service Declaration,
    pub(crate) key_choice: &'service KeyChoice,
    pub(crate) consents: &'service [Serial],
    pub(crate) phase: Phase,
    pub(crate) report_mode: ReportMode,
}
