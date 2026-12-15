#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct PackageSummary {
    packages: usize,
    placements: usize,
    removals: usize,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct PackageSummaryParts {
    pub packages: usize,
    pub placements: usize,
    pub removals: usize,
}

impl From<PackageSummaryParts> for PackageSummary {
    fn from(parts: PackageSummaryParts) -> Self {
        let PackageSummaryParts {
            packages,
            placements,
            removals,
        } = parts;
        Self {
            packages,
            placements,
            removals,
        }
    }
}

impl PackageSummary {
    #[must_use]
    pub fn packages(&self) -> usize {
        self.packages
    }

    #[must_use]
    pub fn placements(&self) -> usize {
        self.placements
    }

    #[must_use]
    pub fn removals(&self) -> usize {
        self.removals
    }
}
