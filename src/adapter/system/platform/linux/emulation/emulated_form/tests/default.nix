{ nixpkgs }:
let
  emulated_form = import ../. {
    inherit (nixpkgs) lib;
    machine_value = _: {
      outcome = { };
      flavor_order = [ "desktop" ];
    };
    channels.emulation = { };
    realization_offers = _: {
      records = [
        {
          path = [
            "system"
            "storage"
            "unlocking"
            "factors"
            "image"
          ];
          value = offer // {
            settings.adapters.firmware.image = "/emulated";
            firmware_image = "/emulated";
            refusal.settings.adapters.firmware.image = "/refused";
          };
        }
        {
          path = [
            "flavors"
            "desktop"
            "hardware"
            "battery"
          ];
          value = offer // {
            removal = true;
          };
        }
        {
          path = [
            "system"
            "storage"
            "unlocking"
          ];
          value = offer // {
            passphrase_prompts = [ "Passphrase: " ];
            refusal_reports = [ "No key opens" ];
          };
        }
      ];
    };
  };
  offer = {
    settings = { };
    removal = false;
    passphrase_prompts = [ ];
    refusal_reports = [ ];
    firmware_image = null;
    refusal = null;
    rescue = null;
  };
  configuration = {
    system.storage.unlocking = {
      adapter = "cryptsetup";
      factors.image = {
        adapter = "firmware";
        adapters.firmware.image = "/dev/mtd0";
      };
    };
    flavors.desktop.hardware = {
      battery.adapter = "thinkpad";
      processor.adapter = "amd";
    };
  };
  form = emulated_form configuration;
  image =
    stated: stated.system.storage.unlocking.factors.image.adapters.firmware.image;
in
[
  {
    name =
      "an emulated configuration lays the settings of every offer over its node and leaves out"
      + " every node that offers its removal";
    outcome = {
      image = image (form.configuration { refusal = false; });
      hardware = (form.configuration { refusal = false; }).flavors.desktop.hardware;
    };
    expectation = {
      image = "/emulated";
      hardware.processor.adapter = "amd";
    };
  }
  {
    name = "a refusal lays the settings of its refusal over those of the emulation";
    outcome = image (form.configuration { refusal = true; });
    expectation = "/refused";
  }
  {
    name = "the form gathers the prompts, the reports, the image and the presence of a refusal";
    outcome = {
      inherit (form)
        passphrase_prompts
        refusal_reports
        firmware_image
        rescue
        refusal_presence
        ;
    };
    expectation = {
      passphrase_prompts = [ "Passphrase: " ];
      refusal_reports = [ "No key opens" ];
      firmware_image = "/emulated";
      rescue = null;
      refusal_presence = true;
    };
  }
]
