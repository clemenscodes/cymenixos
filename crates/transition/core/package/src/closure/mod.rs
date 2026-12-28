use alloc::borrow::ToOwned;
use alloc::collections::BTreeMap;
use alloc::collections::BTreeSet;
use alloc::string::String;
use alloc::vec;
use alloc::vec::Vec;

use crate::package::Package;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct Closure {
    packages: Vec<Package>,
}

impl From<Vec<Package>> for Closure {
    fn from(mut packages: Vec<Package>) -> Self {
        packages.sort();
        Self { packages }
    }
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
struct Visit {
    source: String,
    reference_index: usize,
}

impl Closure {
    #[must_use]
    pub fn packages(&self) -> &[Package] {
        &self.packages
    }

    #[must_use]
    pub fn ordered_packages(&self) -> Vec<Package> {
        let package_table: BTreeMap<&str, &Package> = self
            .packages
            .iter()
            .map(|package| (package.source(), package))
            .collect();
        let mut visited_sources = BTreeSet::new();
        let mut ordered_packages = Vec::new();
        for root_package in &self.packages {
            let root_source = root_package.source().to_owned();
            if !visited_sources.insert(root_source.clone()) {
                continue;
            }
            let mut visit_stack = vec![Visit {
                source: root_source,
                reference_index: 0,
            }];
            while let Some(visit) = visit_stack.last_mut() {
                let Some(package) = package_table.get(visit.source.as_str()) else {
                    visit_stack.pop();
                    continue;
                };
                let maybe_reference = package.references().get(visit.reference_index);
                visit.reference_index += 1;
                let Some(reference) = maybe_reference else {
                    ordered_packages.push((*package).clone());
                    visit_stack.pop();
                    continue;
                };
                let is_new_package = reference.as_str() != package.source()
                    && package_table.contains_key(reference.as_str())
                    && visited_sources.insert(reference.clone());
                if is_new_package {
                    visit_stack.push(Visit {
                        source: reference.clone(),
                        reference_index: 0,
                    });
                }
            }
        }
        ordered_packages
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::package::PackageParts;

    fn package_factory(source: &str, references: &[&str]) -> Package {
        Package::from(PackageParts {
            source: source.to_owned(),
            name: source.to_owned(),
            version: String::new(),
            licenses: Vec::new(),
            references: references.iter().copied().map(str::to_owned).collect(),
        })
    }

    #[test]
    fn every_package_follows_the_packages_it_references() {
        let closure = Closure::from(vec![
            package_factory("a", &["a", "c", "b"]),
            package_factory("b", &["c"]),
            package_factory("c", &["c"]),
        ]);

        let sources: Vec<String> = closure
            .ordered_packages()
            .iter()
            .map(|package| package.source().to_owned())
            .collect();

        assert_eq!(sources, ["c", "b", "a"]);
    }

    #[test]
    fn a_reference_outside_the_closure_is_no_package_of_the_order() {
        let closure = Closure::from(vec![package_factory("a", &["outside"])]);

        let count = closure.ordered_packages().len();

        assert_eq!(count, 1);
    }
}
