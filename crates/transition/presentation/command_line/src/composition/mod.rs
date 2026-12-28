use transition_application::composition;

pub struct Composition;

impl composition::Composition for Composition {
    type FileSystem = transition_infrastructure_file_system_standard::FileSystem;
    type RecordReader = transition_infrastructure_record_reader_json_file::RecordReader;
    type StateStore = transition_infrastructure_state_store_file_system::StateStore;
    type AccountDatabase = transition_infrastructure_account_database_etc_files::AccountDatabase;
    type ProfileStore = transition_infrastructure_profile_store_nix_profile::ProfileStore;
    type ProgramRunner = transition_infrastructure_program_runner_child_process::ProgramRunner;
    type PackageStore = transition_infrastructure_package_store_nix_daemon::PackageStore;
    type HashFunction = transition_infrastructure_hash_function_secure_hash_algorithm::HashFunction;
    type ActivityLog = transition_infrastructure_activity_log_standard_error::ActivityLog;
    type VolumeGrowth = transition_infrastructure_volume_growth_child_process::VolumeGrowth;
    type RemoteHost = transition_infrastructure_remote_host_ssh_client::RemoteHost;
    type WakeSender = transition_infrastructure_wake_sender_udp_socket::WakeSender;
    type BroadcastSource = transition_infrastructure_source_broadcast_proc_route::BroadcastSource;
    type CardReader = transition_infrastructure_card_reader_libfido2::CardReader;
    type CardNotice = transition_infrastructure_card_notice_pinentry::CardNotice;
    type Clock = transition_infrastructure_clock_standard::Clock;
    type PassphraseSource = transition_infrastructure_source_passphrase_pinentry::PassphraseSource;
    type SecretDecryption = transition_infrastructure_secret_decryption_pkcs11::SecretDecryption;
    type SecretEncryption = transition_infrastructure_secret_encryption_age::SecretEncryption;
    type SecretExtraction = transition_infrastructure_secret_extraction_sops::SecretExtraction;
    type GenerationComparison =
        transition_infrastructure_generation_comparison_nvd::GenerationComparison;
    type PrivilegeElevation =
        transition_infrastructure_privilege_elevation_sudo::PrivilegeElevation;
    type ReferenceSource = transition_infrastructure_source_reference_json_file::ReferenceSource;
}

impl transition_application::storage::composition::StorageComposition for Composition {
    type DeclarationSource =
        transition_infrastructure_storage_declaration_source_json_file::DeclarationSource;
    type DiskFinder = transition_infrastructure_storage_disk_finder_device_directory::DiskFinder;
    type PartitionTable = transition_infrastructure_storage_partition_table_sfdisk::PartitionTable;
    type ContentReader = transition_infrastructure_storage_content_reader_util_linux::ContentReader;
    type SignatureEraser =
        transition_infrastructure_storage_signature_eraser_wipefs::SignatureEraser;
    type LayerTool = transition_infrastructure_storage_layer_tool_child_process::LayerTool;
    type ConsentSource = transition_infrastructure_storage_consent_source_terminal::ConsentSource;
    type KeyStore = transition_infrastructure_storage_key_store_run_directory::KeyStore;
    type ClosureStore = transition_infrastructure_storage_closure_store_nix_store::ClosureStore;
    type ClosureSupply = crate::closure_supply_choice::ClosureSupplyChoice;
    type MountTable = transition_infrastructure_storage_mount_table_util_linux::MountTable;
    type TreeCopy = transition_infrastructure_storage_tree_copy_standard::TreeCopy;
    type ReportSink = transition_infrastructure_storage_report_sink_standard_output::ReportSink;
}
