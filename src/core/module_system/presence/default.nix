let
  presence_value = name: {
    variant = "presence";
    inherit name;
  };
in
{
  requirement = presence_value "requirement";
  option = presence_value "option";
}
