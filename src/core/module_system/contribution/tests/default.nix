{ module_system }:
let
  inherit (module_system) contribution;
  contributions = [
    {
      services = [ "first service" ];
      steps.root = [ "first mount" ];
      unlock = null;
    }
    {
      steps.console = [ "keyboard layout" ];
      unlock.steps = [ "token" ];
    }
    {
      services = [
        "second service"
        "third service"
      ];
      steps.root = [ "second mount" ];
    }
  ];
in
[
  {
    name = "an addressed contribution states the entries it reaches";
    outcome = contribution.addressed_contribution "receiver" {
      flavor = "desktop";
    } { services = [ ]; };
    expectation = {
      module_system_variant = "contribution";
      receiver = "receiver";
      address.flavor = "desktop";
      value.services = [ ];
    };
  }
  {
    name = "a contribution states its receiver and its value";
    outcome = contribution "receiver" { services = [ ]; };
    expectation = {
      module_system_variant = "contribution";
      receiver = "receiver";
      value.services = [ ];
    };
  }
  {
    name = "the values of a field join every contribution in its order";
    outcome = contribution.values [ "services" ] contributions;
    expectation = [
      "first service"
      "second service"
      "third service"
    ];
  }
  {
    name = "the values of a nested field skip a contribution without it";
    outcome = contribution.values [
      "steps"
      "root"
    ] contributions;
    expectation = [
      "first mount"
      "second mount"
    ];
  }
  {
    name = "a field that no contribution states has no values";
    outcome = contribution.values [
      "steps"
      "resumption"
    ] contributions;
    expectation = [ ];
  }
  {
    name = "a field below an option that is none adds no values";
    outcome = contribution.values [
      "unlock"
      "steps"
    ] contributions;
    expectation = [ "token" ];
  }
]
