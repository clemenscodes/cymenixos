use crate::declaration_document::pool::partition_layer::container::ContainerDocument;
use crate::declaration_document::pool::partition_layer::container::row::volume_head::VolumeHead;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct WorkItem {
    pub volume_head: Option<VolumeHead>,
    pub container: ContainerDocument,
}
