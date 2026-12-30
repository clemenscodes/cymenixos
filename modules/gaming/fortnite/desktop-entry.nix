{
  fetchurl,
  launcher,
  lib,
  makeDesktopItem,
  startPreparation,
  writeShellScript,
}: let
  icon = fetchurl {
    name = "fortnite.png";
    url = "https://cdn1.epicgames.com/item/fn/FNBR_0308_Winterfest_Crop_F-icon_Android_AppIcon_512x512_512x512-08dca98c916544f2bb67832e4aff0166";
    hash = "sha256-xGnibMVkEmUIVxEPEaGnaV63MJIjLb16K0ar4SniYeI=";
  };
  application = "fn:4fe75bbc5a674f4f9b356b5c90567da5:Fortnite";
  startProgram = writeShellScript "fortnite-start" ''
    ${lib.optionalString (startPreparation != null) (lib.getExe startPreparation)}
    exec ${lib.getExe launcher} "com.epicgames.launcher://apps/${application}?action=launch"
  '';
in
  makeDesktopItem {
    name = "fortnite";
    desktopName = "Fortnite";
    comment = "Fortnite through the Epic Games Launcher";
    exec = "${startProgram}";
    icon = "${icon}";
    categories = ["Game"];
    startupWMClass = "fortniteclient-win64-shipping.exe";
  }
