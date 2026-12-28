use std::collections::BTreeMap;

use transition_application::explanation::explanation_outcome::ExplanationOutcome;
use transition_application::reference::reference_adapter::ReferenceAdapter;
use transition_application::reference::reference_instance::ReferenceInstance;
use transition_application::reference::reference_node::ReferenceNode;
use transition_application::reference::setting_record::SettingRecord;
use transition_application::reference::setting_value::SettingValue;
use transition_application::reference::value_origin::ValueOrigin;

const ABSENT_DESCRIPTION: &str = "no description";

fn description_lines(maybe_description: Option<&str>) -> Vec<String> {
    let Some(description) = maybe_description else {
        return vec![ABSENT_DESCRIPTION.to_owned()];
    };
    description
        .lines()
        .filter(|line| !line.starts_with("# ") && !line.trim().is_empty())
        .map(str::to_owned)
        .collect()
}

fn first_sentence(maybe_description: Option<&str>) -> String {
    let lines = description_lines(maybe_description);
    let text = lines.join(" ");
    match text.split_once(". ") {
        Some((sentence, _rest)) => format!("{sentence}."),
        None => text,
    }
}

fn entry_text(entry_names: &BTreeMap<String, String>) -> String {
    let texts: Vec<String> = entry_names
        .iter()
        .map(|(placeholder, name)| format!("{placeholder} {name}"))
        .collect();
    texts.join(", ")
}

fn setting_line(setting: &SettingRecord) -> String {
    let path = setting.path().join(".");
    let type_text = setting.type_text();
    match setting.maybe_default_text() {
        Some(default_text) => format!("setting {path}: {type_text}, default {default_text}"),
        None => format!("setting {path}: {type_text}, required"),
    }
}

fn value_line(value: &SettingValue) -> String {
    let path = value.path().join(".");
    let value_text = value.value_text();
    let origin_text = match value.origin() {
        ValueOrigin::Default => "default",
        ValueOrigin::Configuration => "set",
    };
    format!("setting {path}: {value_text} ({origin_text})")
}

fn instance_line(instance: &ReferenceInstance) -> String {
    let entries = entry_text(instance.entry_names());
    let adapter = instance.maybe_adapter().unwrap_or("none");
    if entries.is_empty() {
        format!("adapter {adapter}")
    } else {
        format!("{entries}: adapter {adapter}")
    }
}

fn root_lines(nodes: &[ReferenceNode]) -> Vec<String> {
    nodes
        .iter()
        .map(|node| {
            let key = node.key();
            let sentence = first_sentence(node.maybe_description());
            format!("{key}: {sentence}")
        })
        .collect()
}

fn node_lines(node: &ReferenceNode, instances: &[ReferenceInstance]) -> Vec<String> {
    let mut lines = vec![node.key().to_owned()];
    lines.extend(description_lines(node.maybe_description()));
    lines.extend(node.settings().iter().map(setting_line));
    lines.extend(node.collection().iter().map(setting_line));
    for adapter in node.adapters() {
        let name = adapter.name();
        let sentence = first_sentence(adapter.maybe_description());
        lines.push(format!("adapter {name}: {sentence}"));
    }
    lines.extend(instances.iter().map(instance_line));
    lines
}

fn adapter_values(adapter: &ReferenceAdapter, instances: &[ReferenceInstance]) -> Vec<String> {
    if instances.is_empty() {
        return adapter.settings().iter().map(setting_line).collect();
    }
    let mut lines = Vec::new();
    for instance in instances {
        let entries = entry_text(instance.entry_names());
        if !entries.is_empty() {
            lines.push(entries);
        }
        let adapter_values = instance
            .values()
            .iter()
            .filter(|value| value.owner() == "adapter")
            .map(value_line);
        lines.extend(adapter_values);
    }
    lines
}

fn adapter_lines(
    node: &ReferenceNode,
    adapter: &ReferenceAdapter,
    instances: &[ReferenceInstance],
) -> Vec<String> {
    let key = node.key();
    let name = adapter.name();
    let mut lines = vec![format!("{key} adapter {name}")];
    lines.extend(description_lines(adapter.maybe_description()));
    lines.extend(adapter_values(adapter, instances));
    for dependency in adapter.dependencies() {
        lines.push(format!("needs {dependency}"));
    }
    lines
}

pub fn describe(outcome: &ExplanationOutcome) -> Vec<String> {
    match outcome {
        ExplanationOutcome::Roots { nodes } => root_lines(nodes),
        ExplanationOutcome::Node { node, instances } => node_lines(node, instances),
        ExplanationOutcome::Adapter {
            node,
            adapter,
            instances,
        } => adapter_lines(node, adapter, instances),
    }
}

#[cfg(test)]
mod tests {
    use transition_application::reference::reference_adapter::parts::ReferenceAdapterParts;
    use transition_application::reference::reference_instance::parts::ReferenceInstanceParts;
    use transition_application::reference::reference_node::parts::ReferenceNodeParts;
    use transition_application::reference::setting_record::parts::SettingRecordParts;
    use transition_application::reference::setting_value::parts::SettingValueParts;

    use super::*;

    fn history_setting() -> SettingRecord {
        SettingRecord::from(SettingRecordParts {
            path: vec!["history".to_owned(), "size".to_owned()],
            type_text: "integer".to_owned(),
            default_text: Some("10000".to_owned()),
            required: false,
        })
    }

    fn zsh() -> ReferenceAdapter {
        ReferenceAdapter::from(ReferenceAdapterParts {
            name: "zsh".to_owned(),
            description: Some("# Zsh\n\nThe shell zsh. It reads its history.".to_owned()),
            settings: vec![history_setting()],
            dependencies: vec!["flavors.(flavor).session.shell.prompt".to_owned()],
        })
    }

    fn desktop_instance(origin: ValueOrigin) -> ReferenceInstance {
        let value = SettingValue::from(SettingValueParts {
            path: vec!["history".to_owned(), "size".to_owned()],
            owner: "adapter".to_owned(),
            value_text: "50000".to_owned(),
            origin,
        });
        ReferenceInstance::from(ReferenceInstanceParts {
            entry_names: BTreeMap::from([("flavor".to_owned(), "desktop".to_owned())]),
            adapter: Some("zsh".to_owned()),
            values: vec![value],
        })
    }

    fn shell() -> ReferenceNode {
        ReferenceNode::from(ReferenceNodeParts {
            key: "flavors.(flavor).session.shell".to_owned(),
            variant: "port".to_owned(),
            cardinality: Some("one".to_owned()),
            cost: None,
            description: Some("# Shell\n\nThe interactive shell. Exactly one.".to_owned()),
            settings: Vec::new(),
            collection: Vec::new(),
            adapters: vec![zsh()],
            instances: Vec::new(),
        })
    }

    #[test]
    fn the_roots_are_one_line_each_with_their_first_sentence() {
        let outcome = ExplanationOutcome::Roots {
            nodes: vec![shell()],
        };

        let lines = describe(&outcome);

        let expectation = vec!["flavors.(flavor).session.shell: The interactive shell.".to_owned()];
        assert_eq!(lines, expectation);
    }

    #[test]
    fn a_node_names_its_description_adapters_and_instances() {
        let instance = desktop_instance(ValueOrigin::Configuration);
        let outcome = ExplanationOutcome::Node {
            node: shell(),
            instances: vec![instance],
        };

        let lines = describe(&outcome);

        let expectation = vec![
            "flavors.(flavor).session.shell".to_owned(),
            "The interactive shell. Exactly one.".to_owned(),
            "adapter zsh: The shell zsh.".to_owned(),
            "flavor desktop: adapter zsh".to_owned(),
        ];
        assert_eq!(lines, expectation);
    }

    #[test]
    fn an_adapter_names_every_value_with_its_origin_and_every_dependency() {
        let set_instance = desktop_instance(ValueOrigin::Configuration);
        let outcome = ExplanationOutcome::Adapter {
            node: shell(),
            adapter: zsh(),
            instances: vec![set_instance],
        };

        let lines = describe(&outcome);

        let expectation = vec![
            "flavors.(flavor).session.shell adapter zsh".to_owned(),
            "The shell zsh. It reads its history.".to_owned(),
            "flavor desktop".to_owned(),
            "setting history.size: 50000 (set)".to_owned(),
            "needs flavors.(flavor).session.shell.prompt".to_owned(),
        ];
        assert_eq!(lines, expectation);
    }

    #[test]
    fn an_adapter_without_an_instance_names_the_type_and_default_of_every_setting() {
        let outcome = ExplanationOutcome::Adapter {
            node: shell(),
            adapter: zsh(),
            instances: Vec::new(),
        };

        let lines = describe(&outcome);

        let setting = "setting history.size: integer, default 10000".to_owned();
        assert!(lines.contains(&setting));
    }

    #[test]
    fn a_value_of_the_default_says_so() {
        let instance = desktop_instance(ValueOrigin::Default);
        let outcome = ExplanationOutcome::Adapter {
            node: shell(),
            adapter: zsh(),
            instances: vec![instance],
        };

        let lines = describe(&outcome);

        let setting = "setting history.size: 50000 (default)".to_owned();
        assert!(lines.contains(&setting));
    }
}
