use crate::permission::principal::Principal;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct GrantParts {
    pub principal: Principal,
    pub resource_name: String,
    pub kind_name: String,
    pub action_names: Vec<String>,
    pub condition_description: Option<String>,
    pub role_name: Option<String>,
    pub mechanism_names: Vec<String>,
}
