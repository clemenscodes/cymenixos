const FLAVOR_SEPARATOR: &str = "/flavors/";
const FIRMWARE_SUFFIX: &str = " through the firmware";

#[must_use]
pub fn machine_generation(generation: &str) -> &str {
    generation
        .split_once(FLAVOR_SEPARATOR)
        .map_or(generation, |(machine, _)| machine)
}

fn flavor_name(generation: &str) -> Option<&str> {
    generation
        .split_once(FLAVOR_SEPARATOR)
        .map(|(_, flavor)| flavor.trim_end_matches('/'))
}

fn generation_text(ordinal: Option<u64>) -> String {
    ordinal.map_or_else(
        || "a generation outside the profile".to_owned(),
        |ordinal| format!("generation {ordinal}"),
    )
}

#[must_use]
pub fn activation_line(generation: &str, ordinal: Option<u64>) -> String {
    let generation_text = generation_text(ordinal);
    match flavor_name(generation) {
        Some(flavor) => format!("activated flavor {flavor} of {generation_text}"),
        None => format!("activated {generation_text}"),
    }
}

#[must_use]
pub fn boot_line(ordinal: Option<u64>) -> String {
    format!("{} starts at the next boot", generation_text(ordinal))
}

#[must_use]
pub fn switch_line(ordinal: Option<u64>) -> String {
    format!("switched to {}", generation_text(ordinal))
}

#[must_use]
pub fn installation_line(ordinal: Option<u64>) -> String {
    format!("installed {}", generation_text(ordinal))
}

#[must_use]
pub fn selection_line(flavor: &str, ordinal: Option<usize>, selection: &str) -> String {
    let generation_text = ordinal.map_or_else(
        || "the newest generation".to_owned(),
        |ordinal| format!("generation {ordinal}"),
    );
    let firmware_text = if selection.ends_with(FIRMWARE_SUFFIX) {
        FIRMWARE_SUFFIX
    } else {
        ""
    };
    format!("flavor {flavor} of {generation_text} starts at the next boot{firmware_text}")
}

#[must_use]
pub fn home_activation_line(account: &str) -> String {
    format!("home of {account} activated")
}

#[must_use]
pub fn home_switch_line(account: &str, ordinal: Option<u64>) -> String {
    format!("home of {account} switched to {}", home_text(ordinal))
}

#[must_use]
pub fn home_return_line(account: &str, ordinal: Option<u64>) -> String {
    format!("home of {account} rolled back to {}", home_text(ordinal))
}

fn home_text(ordinal: Option<u64>) -> String {
    ordinal.map_or_else(
        || "the home of the machine".to_owned(),
        |ordinal| format!("generation {ordinal}"),
    )
}

#[cfg(test)]
mod tests {
    use super::*;

    const FLAVOR_GENERATION: &str = "/nix/store/a-machine/flavors/desktop";

    #[test]
    fn an_activation_names_the_flavor_and_the_generation_without_a_path() {
        let lines = [
            activation_line(FLAVOR_GENERATION, Some(3)),
            activation_line(FLAVOR_GENERATION, None),
            activation_line("/nix/store/a-machine", Some(2)),
        ];

        assert_eq!(
            lines,
            [
                "activated flavor desktop of generation 3",
                "activated flavor desktop of a generation outside the profile",
                "activated generation 2",
            ]
        );
    }

    #[test]
    fn the_machine_generation_of_a_flavor_generation_is_the_path_before_its_flavors() {
        assert_eq!(
            machine_generation(FLAVOR_GENERATION),
            "/nix/store/a-machine"
        );
        assert_eq!(
            machine_generation("/nix/store/a-machine"),
            "/nix/store/a-machine"
        );
    }

    #[test]
    fn a_boot_a_switch_and_an_installation_name_their_generation() {
        let lines = [
            boot_line(Some(4)),
            switch_line(Some(4)),
            installation_line(Some(1)),
        ];

        assert_eq!(
            lines,
            [
                "generation 4 starts at the next boot",
                "switched to generation 4",
                "installed generation 1",
            ]
        );
    }

    #[test]
    fn a_selection_names_the_flavor_its_generation_and_the_firmware() {
        let lines = [
            selection_line("eac", Some(5), "eac through the firmware"),
            selection_line("desktop", None, ">1>0"),
        ];

        assert_eq!(
            lines,
            [
                "flavor eac of generation 5 starts at the next boot through the firmware",
                "flavor desktop of the newest generation starts at the next boot",
            ]
        );
    }

    #[test]
    fn a_home_names_its_account_and_its_generation() {
        let lines = [
            home_activation_line("alice"),
            home_switch_line("carol", Some(2)),
            home_return_line("carol", Some(1)),
            home_return_line("carol", None),
        ];

        assert_eq!(
            lines,
            [
                "home of alice activated",
                "home of carol switched to generation 2",
                "home of carol rolled back to generation 1",
                "home of carol rolled back to the home of the machine",
            ]
        );
    }
}
