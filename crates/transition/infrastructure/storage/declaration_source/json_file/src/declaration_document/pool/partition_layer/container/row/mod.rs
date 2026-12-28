pub mod subpool;
pub mod volume_head;

use crate::declaration_document::file_system::FileSystemDocument;
use crate::declaration_document::pool::partition_layer::container::opening::OpeningDocument;
use subpool::SubpoolRow;
use volume_head::VolumeHead;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ContainerRow {
    pub volume_head: Option<VolumeHead>,
    pub openings: Vec<OpeningDocument>,
    pub subpool: Option<SubpoolRow>,
    pub file_system: Option<FileSystemDocument>,
    pub shrinkage: Option<String>,
}
