use transition_core_package::closure;

use crate::package::Package;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct Closure {
    closure: closure::Closure,
}

impl From<Vec<Package>> for Closure {
    fn from(packages: Vec<Package>) -> Self {
        let core_packages: Vec<_> = packages.into_iter().map(Into::into).collect();
        let closure = closure::Closure::from(core_packages);
        Self { closure }
    }
}

impl Closure {
    #[must_use]
    pub fn packages(&self) -> Vec<Package> {
        self.closure
            .packages()
            .iter()
            .cloned()
            .map(Package::from)
            .collect()
    }

    #[must_use]
    pub fn ordered_packages(&self) -> Vec<Package> {
        self.closure
            .ordered_packages()
            .into_iter()
            .map(Package::from)
            .collect()
    }
}
