use alloc::borrow::ToOwned;
use alloc::collections::BTreeMap;
use alloc::format;
use alloc::string::String;
use alloc::vec::Vec;
use core::fmt;

use crate::Error;

const CAPABILITY_NAMES: [&str; 41] = [
    "cap_chown",
    "cap_dac_override",
    "cap_dac_read_search",
    "cap_fowner",
    "cap_fsetid",
    "cap_kill",
    "cap_setgid",
    "cap_setuid",
    "cap_setpcap",
    "cap_linux_immutable",
    "cap_net_bind_service",
    "cap_net_broadcast",
    "cap_net_admin",
    "cap_net_raw",
    "cap_ipc_lock",
    "cap_ipc_owner",
    "cap_sys_module",
    "cap_sys_rawio",
    "cap_sys_chroot",
    "cap_sys_ptrace",
    "cap_sys_pacct",
    "cap_sys_admin",
    "cap_sys_boot",
    "cap_sys_nice",
    "cap_sys_resource",
    "cap_sys_time",
    "cap_sys_tty_config",
    "cap_mknod",
    "cap_lease",
    "cap_audit_write",
    "cap_audit_control",
    "cap_setfcap",
    "cap_mac_override",
    "cap_mac_admin",
    "cap_syslog",
    "cap_wake_alarm",
    "cap_block_suspend",
    "cap_audit_read",
    "cap_perfmon",
    "cap_bpf",
    "cap_checkpoint_restore",
];
const EVERY_CAPABILITY: u64 = (1 << CAPABILITY_NAMES.len()) - 1;
const FLAG_NAMES: [char; 3] = ['e', 'i', 'p'];
const OPERATOR_NAMES: [char; 3] = ['=', '+', '-'];

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct Capabilities {
    effective: u64,
    inheritable: u64,
    permitted: u64,
}

fn try_read_listing(listing: &str, text: &str) -> Result<u64, Error> {
    let mut selection = 0;
    for name in listing.split(',') {
        let lowercase_name = name.to_ascii_lowercase();
        if lowercase_name == "all" {
            selection |= EVERY_CAPABILITY;
            continue;
        }
        let capability_position = CAPABILITY_NAMES
            .iter()
            .position(|known_name| *known_name == lowercase_name)
            .ok_or_else(|| Error::UnknownCapability {
                text: text.to_owned(),
                name: name.to_owned(),
            })?;
        selection |= 1 << capability_position;
    }
    Ok(selection)
}

fn try_follow_clause(sets: &mut [u64; 3], clause: &str, text: &str) -> Result<(), Error> {
    let malformation = || Error::MalformedCapabilityText {
        text: text.to_owned(),
        clause: clause.to_owned(),
    };
    let operator_position = clause.find(OPERATOR_NAMES).ok_or_else(malformation)?;
    let listing = clause.get(..operator_position).ok_or_else(malformation)?;
    let actions = clause.get(operator_position..).ok_or_else(malformation)?;
    let mut characters = actions.chars().peekable();
    let mut operator = characters.next().ok_or_else(malformation)?;
    let selection = if listing.is_empty() {
        if operator != '=' {
            return Err(malformation());
        }
        EVERY_CAPABILITY
    } else {
        try_read_listing(listing, text)?
    };
    if operator == '=' {
        for set in sets.iter_mut() {
            *set &= !selection;
        }
        if let Some(next) = characters.next_if(|next| *next == '+' || *next == '-') {
            if listing.is_empty() {
                return Err(malformation());
            }
            operator = next;
        }
    }
    loop {
        let Some(flag) = characters.next() else {
            if operator == '=' {
                return Ok(());
            }
            return Err(malformation());
        };
        let flag_position = FLAG_NAMES
            .iter()
            .position(|flag_name| *flag_name == flag)
            .ok_or_else(malformation)?;
        let set = sets.get_mut(flag_position).ok_or_else(malformation)?;
        if operator == '-' {
            *set &= !selection;
        } else {
            *set |= selection;
        }
        if characters.peek().is_none() {
            return Ok(());
        }
        if let Some(next) = characters.next_if(|next| *next == '+' || *next == '-') {
            if listing.is_empty() {
                return Err(malformation());
            }
            operator = next;
        }
    }
}

impl TryFrom<&str> for Capabilities {
    type Error = Error;

    fn try_from(text: &str) -> Result<Self, Self::Error> {
        let mut sets = [0; FLAG_NAMES.len()];
        for clause in text.split_ascii_whitespace() {
            try_follow_clause(&mut sets, clause, text)?;
        }
        let [effective, inheritable, permitted] = sets;
        if effective != 0 && (permitted | inheritable) & !effective != 0 {
            return Err(Error::PartialEffectiveCapabilities {
                text: text.to_owned(),
            });
        }
        Ok(Self {
            effective,
            inheritable,
            permitted,
        })
    }
}

impl Capabilities {
    #[must_use]
    pub fn effective(&self) -> u64 {
        self.effective
    }

    #[must_use]
    pub fn inheritable(&self) -> u64 {
        self.inheritable
    }

    #[must_use]
    pub fn permitted(&self) -> u64 {
        self.permitted
    }
}

impl fmt::Display for Capabilities {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        let sets = [self.effective, self.inheritable, self.permitted];
        let mut clauses: BTreeMap<String, Vec<&str>> = BTreeMap::new();
        for (capability_position, name) in CAPABILITY_NAMES.into_iter().enumerate() {
            let selection = 1 << capability_position;
            let flags: String = FLAG_NAMES
                .iter()
                .zip(sets)
                .filter(|(_, set)| set & selection != 0)
                .map(|(flag, _)| flag)
                .collect();
            if !flags.is_empty() {
                clauses.entry(flags).or_default().push(name);
            }
        }
        if clauses.is_empty() {
            return formatter.write_str("=");
        }
        let texts: Vec<String> = clauses
            .iter()
            .map(|(flags, names)| format!("{}={flags}", names.join(",")))
            .collect();
        formatter.write_str(&texts.join(" "))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::string::ToString;
    use alloc::vec;

    const NET_RAW: u64 = 1 << 13;
    const IPC_LOCK: u64 = 1 << 14;
    const SYS_NICE: u64 = 1 << 23;

    fn try_read_sets(capabilities: Result<Capabilities, Error>) -> Result<[u64; 3], Error> {
        capabilities.map(|value| [value.effective(), value.inheritable(), value.permitted()])
    }

    #[test]
    fn a_capability_raised_into_the_effective_and_permitted_sets_parses() {
        let text = "cap_net_raw+ep";

        let capabilities = Capabilities::try_from(text);

        assert_eq!(try_read_sets(capabilities), Ok([NET_RAW, 0, NET_RAW]));
    }

    #[test]
    fn an_assignment_parses_as_cap_from_text_reads_it() {
        let text = "cap_ipc_lock=ep";

        let capabilities = Capabilities::try_from(text);

        assert_eq!(try_read_sets(capabilities), Ok([IPC_LOCK, 0, IPC_LOCK]));
    }

    #[test]
    fn a_name_in_capital_letters_parses() {
        let text = "CAP_SYS_NICE+ep";

        let capabilities = Capabilities::try_from(text);

        assert_eq!(try_read_sets(capabilities), Ok([SYS_NICE, 0, SYS_NICE]));
    }

    #[test]
    fn a_list_of_names_and_several_clauses_combine() {
        let text = "cap_net_raw,cap_sys_nice+ip cap_ipc_lock+i";

        let capabilities = Capabilities::try_from(text);

        let inheritable = NET_RAW | SYS_NICE | IPC_LOCK;
        assert_eq!(
            try_read_sets(capabilities),
            Ok([0, inheritable, NET_RAW | SYS_NICE])
        );
    }

    #[test]
    fn a_removal_and_an_assignment_after_an_operator_change_the_sets() {
        let text = "cap_net_raw+eip-i cap_ipc_lock=+ep cap_sys_nice=p cap_sys_nice-p";

        let capabilities = Capabilities::try_from(text);

        let raised = NET_RAW | IPC_LOCK;
        assert_eq!(try_read_sets(capabilities), Ok([raised, 0, raised]));
    }

    #[test]
    fn an_assignment_without_a_list_empties_every_set() {
        let text = "cap_net_raw+ep =";

        let capabilities = Capabilities::try_from(text);

        assert_eq!(try_read_sets(capabilities), Ok([0, 0, 0]));
    }

    #[test]
    fn the_name_all_selects_every_capability() {
        let text = "all=p";

        let capabilities = Capabilities::try_from(text);

        assert_eq!(try_read_sets(capabilities), Ok([0, 0, EVERY_CAPABILITY]));
    }

    #[test]
    fn an_unknown_name_is_an_error() {
        let text = "cap_net_raw,cap_teleport+ep";

        let capabilities = Capabilities::try_from(text);

        let expectation = Err(Error::UnknownCapability {
            text: text.to_owned(),
            name: "cap_teleport".to_owned(),
        });
        assert_eq!(capabilities, expectation);
    }

    #[test]
    fn an_addition_without_a_list_is_an_error() {
        let text = "+ep";

        let capabilities = Capabilities::try_from(text);

        let expectation = Err(Error::MalformedCapabilityText {
            text: text.to_owned(),
            clause: "+ep".to_owned(),
        });
        assert_eq!(capabilities, expectation);
    }

    #[test]
    fn an_operator_without_flags_or_with_an_unknown_flag_is_an_error() {
        let texts = [
            "cap_net_raw+",
            "cap_net_raw+x",
            "cap_net_raw=+",
            "cap_net_raw",
        ];

        let outcomes: Vec<bool> = texts
            .iter()
            .map(|text| {
                matches!(
                    Capabilities::try_from(*text),
                    Err(Error::MalformedCapabilityText { .. })
                )
            })
            .collect();

        assert_eq!(outcomes, vec![true, true, true, true]);
    }

    #[test]
    fn an_effective_set_that_omits_a_permitted_capability_is_an_error() {
        let text = "cap_net_raw+p cap_sys_nice+ep";

        let capabilities = Capabilities::try_from(text);

        let expectation = Err(Error::PartialEffectiveCapabilities {
            text: text.to_owned(),
        });
        assert_eq!(capabilities, expectation);
    }

    #[test]
    fn capabilities_display_as_text_that_parses_into_the_same_capabilities() {
        let text = "cap_sys_nice,cap_net_raw+ip cap_ipc_lock+i";
        let capabilities = Capabilities::try_from(text);

        let display = capabilities.map(|value| value.to_string());
        let round_trip = display
            .clone()
            .and_then(|displayed| Capabilities::try_from(displayed.as_str()));

        assert_eq!(
            display,
            Ok("cap_ipc_lock=i cap_net_raw,cap_sys_nice=ip".to_owned())
        );
        assert_eq!(round_trip, Capabilities::try_from(text));
    }

    #[test]
    fn empty_capabilities_display_as_an_assignment_without_a_list() {
        let text = "";

        let display = Capabilities::try_from(text).map(|value| value.to_string());

        assert_eq!(display, Ok("=".to_owned()));
    }
}
