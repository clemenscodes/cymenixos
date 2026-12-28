use crate::storage::composition::StorageComposition;
use crate::transition::Transition;

pub struct StorageServiceParts<C: StorageComposition> {
    pub declaration_source: C::DeclarationSource,
    pub disk_finder: C::DiskFinder,
    pub partition_table: C::PartitionTable,
    pub content_reader: C::ContentReader,
    pub signature_eraser: C::SignatureEraser,
    pub layer_tool: C::LayerTool,
    pub consent_source: C::ConsentSource,
    pub key_store: C::KeyStore,
    pub closure_store: C::ClosureStore,
    pub closure_supply: C::ClosureSupply,
    pub mount_table: C::MountTable,
    pub tree_copy: C::TreeCopy,
    pub report_sink: C::ReportSink,
    pub transition: Transition<C>,
    pub clock: C::Clock,
}
