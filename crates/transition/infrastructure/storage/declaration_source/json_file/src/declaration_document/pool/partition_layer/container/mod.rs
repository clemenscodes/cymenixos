pub mod opening;
mod row;
pub mod subpool;
mod work_item;

use transition_application::storage::declaration::container::Container;
use transition_application::storage::declaration::container::parts::ContainerParts;
use transition_application::storage::declaration::device_path::DevicePath;
use transition_application::storage::declaration::file_system::FileSystem;
use transition_application::storage::declaration::layer_name::LayerName;
use transition_application::storage::declaration::opening::Opening;
use transition_application::storage::declaration::subpool::Subpool;
use transition_application::storage::declaration::subpool::parts::SubpoolParts;
use transition_application::storage::declaration::tool::Tool;
use transition_application::storage::declaration::tools::Tools;
use transition_application::storage::declaration::volume::Volume;
use transition_application::storage::declaration::volume::parts::VolumeParts;

use crate::declaration_document::file_system::FileSystemDocument;
use opening::OpeningDocument;
use row::ContainerRow;
use row::subpool::SubpoolRow;
use row::volume_head::VolumeHead;
use subpool::SubpoolDocument;
use subpool::parts::SubpoolDocumentParts;
use subpool::volume::parts::VolumeDocumentParts;
use work_item::WorkItem;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ContainerDocument {
    pub openings: Vec<OpeningDocument>,
    pub subpool: Option<SubpoolDocument>,
    pub file_system: Option<FileSystemDocument>,
    pub shrinkage: Option<String>,
}

fn flatten_container(document: ContainerDocument) -> Vec<ContainerRow> {
    let mut rows = Vec::new();
    let root_item = WorkItem {
        volume_head: None,
        container: document,
    };
    let mut work_items = vec![root_item];
    while let Some(work_item) = work_items.pop() {
        let WorkItem {
            volume_head,
            container,
        } = work_item;
        let ContainerDocument {
            openings,
            subpool: declared_subpool,
            file_system,
            shrinkage,
        } = container;
        let position = rows.len();
        let mut subpool = None;
        if let Some(subpool_document) = declared_subpool {
            let SubpoolDocumentParts { tools, volumes } =
                SubpoolDocumentParts::from(subpool_document);
            for volume_document in volumes.into_iter().rev() {
                let VolumeDocumentParts {
                    name,
                    device,
                    tools: volume_tools,
                    container: volume_container,
                } = VolumeDocumentParts::from(volume_document);
                let head = VolumeHead {
                    parent_position: position,
                    name,
                    device,
                    tools: volume_tools,
                };
                work_items.push(WorkItem {
                    volume_head: Some(head),
                    container: volume_container,
                });
            }
            subpool = Some(SubpoolRow {
                tools,
                volumes: Vec::new(),
            });
        }
        rows.push(ContainerRow {
            volume_head,
            openings,
            subpool,
            file_system,
            shrinkage,
        });
    }
    rows
}

fn assemble_subpool(row: SubpoolRow) -> Subpool {
    let SubpoolRow { tools, mut volumes } = row;
    volumes.reverse();
    let parts = SubpoolParts {
        tools: Tools::from(tools),
        volumes,
    };
    Subpool::from(parts)
}

impl From<ContainerDocument> for Container {
    fn from(document: ContainerDocument) -> Self {
        let mut rows = flatten_container(document);
        let mut root = Self::default();
        while let Some(row) = rows.pop() {
            let ContainerRow {
                volume_head,
                openings,
                subpool: subpool_row,
                file_system,
                shrinkage,
            } = row;
            let parts = ContainerParts {
                openings: openings.into_iter().map(Opening::from).collect(),
                subpool: subpool_row.map(assemble_subpool),
                file_system: file_system.map(FileSystem::from),
                shrinkage: shrinkage.map(Tool::from),
            };
            let container = Self::from(parts);
            let Some(head) = volume_head else {
                root = container;
                continue;
            };
            let VolumeHead {
                parent_position,
                name,
                device,
                tools,
            } = head;
            let volume_parts = VolumeParts {
                name: LayerName::from(name),
                device: DevicePath::from(device),
                tools: Tools::from(tools),
                container,
            };
            let volume = Volume::from(volume_parts);
            let parent_subpool = rows
                .get_mut(parent_position)
                .and_then(|parent| parent.subpool.as_mut());
            if let Some(parent_subpool) = parent_subpool {
                parent_subpool.volumes.push(volume);
            }
        }
        root
    }
}
