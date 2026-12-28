#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct PackageSummary {
    packages: usize,
    creations: usize,
    removals: usize,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct PackageSummaryParts {
    pub packages: usize,
    pub creations: usize,
    pub removals: usize,
}

impl From<PackageSummaryParts> for PackageSummary {
    fn from(parts: PackageSummaryParts) -> Self {
        let PackageSummaryParts {
            packages,
            creations,
            removals,
        } = parts;
        Self {
            packages,
            creations,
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
    pub fn creations(&self) -> usize {
        self.creations
    }

    #[must_use]
    pub fn removals(&self) -> usize {
        self.removals
    }
}
