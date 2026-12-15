use transition_application::composition;

pub struct Composition;

impl composition::Composition for Composition {
    type FileSystem = transition_adapter_file_system_standard::FileSystem;
    type RecordReader = transition_adapter_record_reader_json_file::RecordReader;
    type StateStore = transition_adapter_state_store_file_system::StateStore;
    type AccountDatabase = transition_adapter_account_database_etc_files::AccountDatabase;
    type ProfileStore = transition_adapter_profile_store_nix_profile::ProfileStore;
    type ProgramRunner = transition_adapter_program_runner_child_process::ProgramRunner;
    type PackageStore = transition_adapter_package_store_nix_daemon::PackageStore;
    type HashFunction = transition_adapter_hash_function_secure_hash_algorithm::HashFunction;
    type ActivityLog = transition_adapter_activity_log_standard_error::ActivityLog;
    type VolumeGrowth = transition_adapter_volume_growth_child_process::VolumeGrowth;
    type RemoteHost = transition_adapter_remote_host_ssh_client::RemoteHost;
    type WakeSender = transition_adapter_wake_sender_udp_socket::WakeSender;
    type BroadcastSource = transition_adapter_source_broadcast_proc_route::BroadcastSource;
    type CardReader = transition_adapter_card_reader_libfido2::CardReader<
        transition_adapter_source_passphrase_pinentry::PassphraseSource,
        transition_adapter_card_notice_pinentry::CardNotice,
    >;
    type PassphraseSource = transition_adapter_source_passphrase_pinentry::PassphraseSource;
    type SecretDecryption = transition_adapter_secret_decryption_pkcs11::SecretDecryption<
        transition_adapter_source_passphrase_pinentry::PassphraseSource,
        transition_adapter_card_notice_pinentry::CardNotice,
    >;
    type SecretEncryption = transition_adapter_secret_encryption_age::SecretEncryption;
    type SecretExtraction = transition_adapter_secret_extraction_sops::SecretExtraction;
    type GenerationComparison = transition_adapter_generation_comparison_nvd::GenerationComparison;
    type PrivilegeElevation = transition_adapter_privilege_elevation_sudo::PrivilegeElevation;
    type ReferenceSource = transition_adapter_source_reference_json_file::ReferenceSource;
}

impl transition_application::storage::composition::StorageComposition for Composition {
    type DeclarationSource =
        transition_adapter_storage_declaration_source_json_file::DeclarationSource;
    type DiskFinder = transition_adapter_storage_disk_finder_device_directory::DiskFinder;
    type PartitionTable = transition_adapter_storage_partition_table_sfdisk::PartitionTable;
    type ContentReader = transition_adapter_storage_content_reader_util_linux::ContentReader;
    type SignatureEraser = transition_adapter_storage_signature_eraser_wipefs::SignatureEraser;
    type LayerTool = transition_adapter_storage_layer_tool_child_process::LayerTool;
    type ConsentSource = transition_adapter_storage_consent_source_terminal::ConsentSource;
    type KeyStore = transition_adapter_storage_key_store_run_directory::KeyStore;
    type ClosureStore = transition_adapter_storage_closure_store_nix_store::ClosureStore;
    type ClosureSupply = crate::closure_supply_choice::ClosureSupplyChoice;
    type MountTable = transition_adapter_storage_mount_table_util_linux::MountTable;
    type TreePlacement = transition_adapter_storage_tree_placement_standard::TreePlacement;
    type ReportSink = transition_adapter_storage_report_sink_standard_output::ReportSink;
}
