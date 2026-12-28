pub mod parts;
pub(crate) mod source;

use domain_driven_design_application::factory::Factory;
use transition_core_storage_arrangement::layout;
use transition_core_storage_arrangement::layout_factory::LayoutFactory;

use crate::storage::arrangement::Arrangement;
use crate::storage::arrangement::layout_error::LayoutError;
use crate::storage::arrangement::slot::Slot;
use crate::storage::disk::sector_size::SectorSize;
use crate::storage::partition::identifier::Identifier;
use crate::storage::table::scheme::Scheme;
use parts::LayoutParts;
use source::LayoutSource;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Layout {
    scheme: Scheme,
    identifier: Identifier,
    sector_size: SectorSize,
    slots: Vec<Slot>,
}

impl TryFrom<LayoutParts<'_>> for Layout {
    type Error = LayoutError;

    fn try_from(parts: LayoutParts<'_>) -> Result<Self, Self::Error> {
        let source = LayoutSource::from(parts);
        let layout = LayoutFactory.try_create_product(source.parts())?;
        Ok(Self::from(layout))
    }
}

impl From<layout::Layout> for Layout {
    fn from(layout: layout::Layout) -> Self {
        Self {
            scheme: layout.scheme().clone().into(),
            identifier: layout.identifier().clone().into(),
            sector_size: layout.sector_size().into(),
            slots: layout.slots().iter().cloned().map(Slot::from).collect(),
        }
    }
}

impl Layout {
    #[must_use]
    pub fn scheme(&self) -> &Scheme {
        &self.scheme
    }

    #[must_use]
    pub fn identifier(&self) -> &Identifier {
        &self.identifier
    }

    #[must_use]
    pub fn sector_size(&self) -> SectorSize {
        self.sector_size
    }

    #[must_use]
    pub fn slots(&self) -> &[Slot] {
        &self.slots
    }

    #[must_use]
    pub fn arrangements(&self) -> Vec<&Arrangement> {
        self.slots
            .iter()
            .filter_map(Slot::maybe_arrangement)
            .collect()
    }
}
