use crate::composition::Composition;

pub struct TransitionParts<C: Composition> {
    pub file_system: C::FileSystem,
    pub record_reader: C::RecordReader,
    pub state_store: C::StateStore,
    pub account_database: C::AccountDatabase,
    pub profile_store: C::ProfileStore,
    pub plan_runner: C::PlanRunner,
}
