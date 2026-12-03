use transition_application::composition;

pub struct Composition;

impl composition::Composition for Composition {
    type FileSystem = transition_adapter_file_system_standard::FileSystem;
    type RecordReader = transition_adapter_record_reader_json_file::RecordReader;
    type StateStore = transition_adapter_state_store_file_system::StateStore;
    type AccountDatabase = transition_adapter_account_database_etc_files::AccountDatabase;
    type ProfileStore = transition_adapter_profile_store_nix_profile::ProfileStore;
    type PlanRunner = transition_adapter_plan_runner_child_process::PlanRunner;
    type PackageStore = transition_adapter_package_store_nix_daemon::PackageStore;
}
