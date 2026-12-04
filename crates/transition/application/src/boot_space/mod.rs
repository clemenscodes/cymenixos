const STORE_PREFIX: &str = "/nix/store/";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct BootSpaceParts {
    pub needed_bytes: u64,
    pub available_bytes: u64,
    pub stale_bytes: u64,
    pub growth_presence: bool,
    pub releasable_count: usize,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum BootSpaceStep {
    Placement,
    Removal,
    Growth,
    Release,
    Shortage {
        needed_bytes: u64,
        available_bytes: u64,
    },
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct BootSpaceRule;

impl BootSpaceRule {
    #[must_use]
    pub fn decide_step(self, parts: BootSpaceParts) -> BootSpaceStep {
        let BootSpaceParts {
            needed_bytes,
            available_bytes,
            stale_bytes,
            growth_presence,
            releasable_count,
        } = parts;
        let freeable_bytes = available_bytes.saturating_add(stale_bytes);
        if needed_bytes <= available_bytes {
            BootSpaceStep::Placement
        } else if needed_bytes <= freeable_bytes {
            BootSpaceStep::Removal
        } else if growth_presence {
            BootSpaceStep::Growth
        } else if releasable_count > 0 {
            BootSpaceStep::Release
        } else {
            BootSpaceStep::Shortage {
                needed_bytes,
                available_bytes: freeable_bytes,
            }
        }
    }
}

#[must_use]
pub fn boot_file_name(source: &str) -> String {
    let relative_path = source.strip_prefix(STORE_PREFIX).unwrap_or(source);
    relative_path.trim_start_matches('/').replace('/', "-")
}

#[cfg(test)]
mod tests {
    use super::*;

    fn parts_factory(needed_bytes: u64, available_bytes: u64) -> BootSpaceParts {
        BootSpaceParts {
            needed_bytes,
            available_bytes,
            stale_bytes: 0,
            growth_presence: false,
            releasable_count: 0,
        }
    }

    #[test]
    fn files_that_fit_are_placed() {
        let step = BootSpaceRule.decide_step(parts_factory(10, 10));

        assert_eq!(step, BootSpaceStep::Placement);
    }

    #[test]
    fn a_shortage_that_stale_files_cover_removes_them_before_it_grows_the_volume() {
        let parts = BootSpaceParts {
            stale_bytes: 1,
            growth_presence: true,
            releasable_count: 1,
            ..parts_factory(11, 10)
        };

        let step = BootSpaceRule.decide_step(parts);

        assert_eq!(step, BootSpaceStep::Removal);
    }

    #[test]
    fn stale_files_that_do_not_cover_a_shortage_stay_while_the_volume_grows() {
        let parts = BootSpaceParts {
            stale_bytes: 1,
            growth_presence: true,
            ..parts_factory(12, 10)
        };

        let step = BootSpaceRule.decide_step(parts);

        assert_eq!(step, BootSpaceStep::Growth);
    }

    #[test]
    fn a_shortage_grows_the_volume_before_it_releases_a_generation() {
        let parts = BootSpaceParts {
            growth_presence: true,
            releasable_count: 1,
            ..parts_factory(11, 10)
        };

        let step = BootSpaceRule.decide_step(parts);

        assert_eq!(step, BootSpaceStep::Growth);
    }

    #[test]
    fn a_shortage_without_growth_releases_the_oldest_generation_the_retention_leaves() {
        let parts = BootSpaceParts {
            releasable_count: 2,
            ..parts_factory(11, 10)
        };

        let step = BootSpaceRule.decide_step(parts);

        assert_eq!(step, BootSpaceStep::Release);
    }

    #[test]
    fn a_shortage_nothing_resolves_is_refused_with_the_space_it_could_free() {
        let parts = BootSpaceParts {
            stale_bytes: 2,
            ..parts_factory(13, 10)
        };

        let step = BootSpaceRule.decide_step(parts);

        let expectation = BootSpaceStep::Shortage {
            needed_bytes: 13,
            available_bytes: 12,
        };
        assert_eq!(step, expectation);
    }

    #[test]
    fn a_boot_file_is_named_by_its_path_in_the_store() {
        let name = boot_file_name("/nix/store/abc-linux-6.18/bzImage");

        assert_eq!(name, "abc-linux-6.18-bzImage");
    }
}
