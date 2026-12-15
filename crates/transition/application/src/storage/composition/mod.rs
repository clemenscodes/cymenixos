use crate::composition::Composition;
use crate::port::storage::closure_store::ClosureStore;
use crate::port::storage::closure_supply::ClosureSupply;
use crate::port::storage::consent_source::ConsentSource;
use crate::port::storage::content_reader::ContentReader;
use crate::port::storage::declaration_source::DeclarationSource;
use crate::port::storage::disk_finder::DiskFinder;
use crate::port::storage::key_store::KeyStore;
use crate::port::storage::layer_tool::LayerTool;
use crate::port::storage::mount_table::MountTable;
use crate::port::storage::partition_table::PartitionTable;
use crate::port::storage::report_sink::ReportSink;
use crate::port::storage::signature_eraser::SignatureEraser;
use crate::port::storage::tree_placement::TreePlacement;

pub trait StorageComposition: Composition {
    type DeclarationSource: DeclarationSource;
    type DiskFinder: DiskFinder;
    type PartitionTable: PartitionTable;
    type ContentReader: ContentReader;
    type SignatureEraser: SignatureEraser;
    type LayerTool: LayerTool;
    type ConsentSource: ConsentSource;
    type KeyStore: KeyStore;
    type ClosureStore: ClosureStore;
    type ClosureSupply: ClosureSupply;
    type MountTable: MountTable;
    type TreePlacement: TreePlacement;
    type ReportSink: ReportSink;
}
