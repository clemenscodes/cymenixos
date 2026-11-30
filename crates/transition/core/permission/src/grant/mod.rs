pub mod parts;

use core::fmt;

use crate::principal::Principal;
use parts::GrantParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Grant {
    principal: Principal,
    resource_name: String,
    kind_name: String,
    action_names: Vec<String>,
    condition_description: Option<String>,
    role_name: Option<String>,
    mechanism_names: Vec<String>,
}

impl From<GrantParts> for Grant {
    fn from(parts: GrantParts) -> Self {
        let GrantParts {
            principal,
            resource_name,
            kind_name,
            action_names,
            condition_description,
            role_name,
            mechanism_names,
        } = parts;
        Self {
            principal,
            resource_name,
            kind_name,
            action_names,
            condition_description,
            role_name,
            mechanism_names,
        }
    }
}

impl Grant {
    #[must_use]
    pub fn principal(&self) -> &Principal {
        &self.principal
    }

    #[must_use]
    pub fn resource_name(&self) -> &str {
        &self.resource_name
    }

    #[must_use]
    pub fn kind_name(&self) -> &str {
        &self.kind_name
    }

    #[must_use]
    pub fn action_names(&self) -> &[String] {
        &self.action_names
    }

    #[must_use]
    pub fn maybe_condition_description(&self) -> Option<&str> {
        self.condition_description.as_deref()
    }

    #[must_use]
    pub fn maybe_role_name(&self) -> Option<&str> {
        self.role_name.as_deref()
    }

    #[must_use]
    pub fn mechanism_names(&self) -> &[String] {
        &self.mechanism_names
    }
}

impl fmt::Display for Grant {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        let resource_name = &self.resource_name;
        let permissions: Vec<String> = self
            .action_names
            .iter()
            .map(|action_name| format!("{resource_name}.{action_name}"))
            .collect();
        let permission_list = permissions.join(", ");
        let principal = &self.principal;
        let basis = match &self.role_name {
            Some(role_name) => format!("the role {role_name}"),
            None => match principal {
                Principal::Account { .. } => "a grant of its own".to_owned(),
                Principal::ServiceIdentity { .. } => "a need of its service".to_owned(),
            },
        };
        write!(
            formatter,
            "{principal} has {permission_list} through {basis}"
        )?;
        if let Some(condition_description) = &self.condition_description {
            write!(formatter, ", {condition_description}")?;
        }
        let mechanism_list = self.mechanism_names.join(" and ");
        write!(formatter, ", by {mechanism_list}")
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    mod fixture {
        use super::*;

        pub fn grant_factory(principal: Principal, role_name: Option<&str>) -> Grant {
            let parts = GrantParts {
                principal,
                resource_name: "audio".to_owned(),
                kind_name: "audio".to_owned(),
                action_names: vec!["use".to_owned()],
                condition_description: Some("in an active local session".to_owned()),
                role_name: role_name.map(str::to_owned),
                mechanism_names: vec!["session_access_control_list".to_owned()],
            };
            Grant::from(parts)
        }
    }

    #[test]
    fn a_grant_of_a_role_reads_with_its_role_its_condition_and_its_mechanism() {
        let principal = Principal::Account {
            name: "alice".to_owned(),
        };
        let role_name = Some("desktop");
        let grant = fixture::grant_factory(principal, role_name);

        let text = grant.to_string();

        assert_eq!(
            text,
            "the account alice has audio.use through the role desktop, \
             in an active local session, by session_access_control_list"
        );
    }

    #[test]
    fn a_grant_of_its_own_reads_as_one() {
        let principal = Principal::Account {
            name: "alice".to_owned(),
        };
        let role_name = None;
        let grant = fixture::grant_factory(principal, role_name);

        let text = grant.to_string();

        assert!(text.contains(" through a grant of its own, "));
    }

    #[test]
    fn the_need_of_a_service_reads_as_a_need() {
        let principal = Principal::ServiceIdentity {
            name: "mpd".to_owned(),
        };
        let role_name = None;
        let grant = fixture::grant_factory(principal, role_name);

        let text = grant.to_string();

        assert!(text.starts_with("the service identity mpd has audio.use through a need"));
    }

    #[test]
    fn every_action_reads_with_its_resource() {
        let parts = GrantParts {
            principal: Principal::Account {
                name: "alice".to_owned(),
            },
            resource_name: "power".to_owned(),
            kind_name: "power".to_owned(),
            action_names: vec!["suspend".to_owned(), "reboot".to_owned()],
            condition_description: None,
            role_name: None,
            mechanism_names: vec!["polkit_rule".to_owned()],
        };
        let grant = Grant::from(parts);

        let text = grant.to_string();

        assert_eq!(
            text,
            "the account alice has power.suspend, power.reboot through a grant of its own, \
             by polkit_rule"
        );
    }
}
