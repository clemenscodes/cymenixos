{lib}: let
  option = type: default: description: lib.mkOption {inherit type default description;};
  switch = option lib.types.bool;
  number = lowest: highest: option (lib.types.numbers.between lowest highest);
  choice = values: option (lib.types.enum values);
  percentage = number 0 100;
  quality = option (lib.types.nullOr (lib.types.ints.between 0 3));
  combatModes = ["None" "ScopeOnly" "ScopeADS" "All" "NotScope" "HipOnly"];
  buildModes = ["None" "Edit" "Build" "All"];
  selection = values: option (lib.types.nullOr (lib.types.enum values)) null;
  itemKind = choice ["Default" "Consumable"] "Default";
in {
  video = {
    frameRateLimit = option lib.types.ints.unsigned 240 "The most frames in a second, 0 for no limit.";
    lowLatency = option (lib.types.ints.between 0 2) 2 "Reflex of NVIDIA: 0 for off, 1 for on, 2 for on with boost.";
    frameRateCounter = switch false "The screen shows the frames in a second.";
    peripheralLighting = switch false "The game controls the lights of the keyboard and the mouse.";
    renderingMode = choice ["DirectX12" "Performance"] "DirectX12" "Performance draws fewer details for more frames in a second.";
    antiAliasingMethod = selection ["DLSS" "TSRLow" "TSREpic"] "How the game smooths edges and raises the resolution, or null for the choice made in the game.";
    dlssQuality = selection ["Performance"] "The resolution from which DLSS computes the picture, or null for the choice made in the game.";
    dynamicResolution = option (lib.types.nullOr lib.types.bool) null "The game changes the resolution during play, or null for the choice made in the game.";
    windowMode = choice ["Fullscreen" "WindowedFullscreen"] "Fullscreen" "How the game uses the screen.";
    motionBlur = switch false "Fast movement blurs the picture.";
    verticalSynchronization = switch false "The picture waits for the screen, which adds delay.";
    virtualizedGeometry = switch false "Nanite, more detailed buildings at the expense of performance.";
    quality = {
      antiAliasing = quality null "Smoothness of edges, from 0 to 3.";
      effects = quality 0 "Quality of effects, from 0 to 3.";
      foliage = quality null "Quality of grass, from 0 to 3.";
      globalIllumination = quality 0 "Quality of indirect light, from 0 to 3.";
      landscape = quality null "Quality of the ground, from 0 to 3.";
      postProcessing = quality 0 "Quality of filters over the picture, from 0 to 3.";
      reflections = quality 0 "Quality of reflections, from 0 to 3.";
      shading = quality null "Quality of materials, from 0 to 3.";
      shadows = quality 0 "Quality of shadows, from 0 to 3.";
      textures = quality 3 "Quality of surfaces, from 0 to 3.";
      viewDistance = quality 3 "Distance at which objects appear, from 0 to 3.";
    };
  };
  game = {
    matchmaking = {
      region = selection ["Automatic" "EU"] "Region of the servers, or null for the choice made in the game.";
      subregion = selection ["Automatic" "DE"] "Part of the region, or null for the choice made in the game.";
    };
    camera = {
      follow = choice ["Off" "Auto" "Lazy"] "Off" "Whether the camera turns behind the character while it runs.";
      firstPersonFieldOfView = number 60 120 70 "Field of view in modes in the first person, in degrees.";
    };
    movement = {
      toggleSprint = switch true "One press starts to sprint, instead of a long press.";
      openDoors = switch true "Doors open when the character runs into them.";
      climbByForward = switch false "The forward key climbs an edge. Off: a long press of the jump key does.";
      hurdleByForward = switch false "The forward key jumps over low obstacles. Off: the jump key does.";
    };
    combat = {
      toggleAim = switch false "One press starts to aim, instead of a long press.";
      aimWhileReloading = switch true "A reload does not end the aiming.";
      swapByLongPress = switch false "A long press of the use key swaps the item in the hand with the one on the ground.";
      equipBetterItems = switch true "A better version of the item in the hand is equipped when it is picked up.";
      markDangerWhileAiming = switch true "A marker set while aiming warns of an enemy.";
      pickUpWeapons = switch true "Weapons on the ground are picked up while a slot is free.";
      swapDualWieldButtons = switch true "Swaps the two fire buttons of the combined shotgun and submachine gun.";
    };
    items = {
      preferredSlots = switch false "A picked up item goes into the slot chosen for its kind.";
      sortConsumablesRight = switch true "Items that heal move to the right end of the inventory.";
      slots = {
        first = itemKind "Kind of the items in slot 1. The default of the game is an assault rifle.";
        second = itemKind "Kind of the items in slot 2. The default of the game is a shotgun.";
        third = itemKind "Kind of the items in slot 3. The default of the game is any kind.";
        fourth = itemKind "Kind of the items in slot 4. The default of the game is any kind.";
        fifth = itemKind "Kind of the items in slot 5. The default of the game is a consumable.";
      };
    };
    building = {
      simpleBuild = switch false "The game chooses the piece. Off: every piece has a key.";
      startWithWall = switch false "The build mode always starts with the first piece instead of the last used one.";
      turboBuild = switch true "A long press builds piece after piece.";
      changeMaterial = switch true "The next material is used when one runs out.";
    };
    editing = {
      simpleEdit = switch false "The game chooses the edit. Off: the tiles are selected by hand.";
      simpleEditByPress = switch true "One press completes a simple edit.";
      disablePreEdit = switch false "A new piece never has an edit chosen before it is built.";
      confirmOnRelease = switch false "The released button confirms an edit.";
      confirmResetOnRelease = switch false "The released button confirms the reset of an edit.";
      showOwnership = switch false "A piece shows whether it can be edited.";
    };
    extras = {
      tips = switch true "Tips appear during the match.";
      turboDelete = switch true "A long press deletes piece after piece in Creative.";
      nvidiaHighlights = switch false "The driver of NVIDIA records highlights.";
    };
    energySaving = {
      sleepMode = choice ["Never" "Minutes15"] "Minutes15" "Time without input after which the game goes to sleep.";
      idle = switch true "The menus draw fewer frames while nothing is pressed.";
      inactiveWindow = switch true "The game draws fewer frames while another window has the focus.";
    };
    replays = {
      battleRoyale = switch true "Matches of Battle Royale are recorded and can be watched again.";
      largeTeams = switch false "Matches of large teams are recorded.";
      creative = switch false "Sessions in Creative are recorded.";
      highQuality = switch false "Recordings are more exact and take more space and performance.";
    };
  };
  mouse = {
    resolution = option (lib.types.nullOr (lib.types.ints.between 100 45000)) null "Resolution of a Razer Viper V3 Pro in DPI, stored in the mouse.";
    sensitivity = {
      horizontal = percentage 8 "Sensitivity of the horizontal axis in percent, as the menu shows it.";
      vertical = percentage 8 "Sensitivity of the vertical axis in percent, as the menu shows it.";
      targeting = percentage 50 "Sensitivity while aiming, in percent of the normal one.";
      scope = percentage 50 "Sensitivity in a scope, in percent of the normal one.";
      building = number 0.1 2 1 "Factor of the sensitivity in the build mode.";
      editing = number 0.1 2 1 "Factor of the sensitivity in the edit mode.";
      firstPerson = number 0.1 2 1 "Factor of the sensitivity in the first person.";
      zoomScaling = choice ["Off" "Legacy" "Standard"] "Legacy" "How the sensitivity follows the zoom of a weapon.";
      invert = switch false "A mouse moved up looks down.";
      invertAircraft = switch false "The same for aircraft.";
      invertFighters = switch false "The same for fighters.";
      aircraft = number 0.1 10 2 "Factor of the sensitivity in aircraft.";
    };
    input = {
      acceleration = switch false "A faster movement of the mouse turns further.";
      ignoreController = switch false "The game ignores every controller.";
      lockToMouse = switch true "The game always shows the keys of the keyboard, also while a controller is used.";
      buildByKeys = choice ["RequireConfirm" "OnRepeat" "Immediate"] "OnRepeat" "Whether the key of a piece also builds it: never, at the second press or at once.";
      maximalTouchpad = switch true "A touchpad works while keys are pressed.";
    };
    offset = {
      combat = choice combatModes "None" "When the mouse moves the reticle before the camera.";
      building = choice buildModes "None" "The same in the build mode.";
      limit = number 0 20 2.5 "How far the reticle leaves the center.";
      centering = number 0 20 2.5 "How fast the camera follows the reticle.";
    };
    diagonals = {
      custom = switch false "The three angles below apply to diagonal running.";
      forward = number 0 90 45 "Angle of running forward and sideways, in degrees.";
      strafe = number 0 180 90 "Angle of running sideways, in degrees.";
      backward = number 90 180 135 "Angle of running backward and sideways, in degrees.";
    };
  };
  audio = {
    volume = {
      main = percentage 100 "Volume of everything.";
      music = percentage 100 "Volume of the music.";
      lobbyMusic = percentage 100 "Volume of the music in the lobby.";
      effects = percentage 100 "Volume of the match, with steps and shots.";
      dialogue = percentage 100 "Volume of speech.";
      voiceChat = percentage 100 "Volume of the other players.";
      cinematics = percentage 100 "Volume of films.";
      pictureInPicture = percentage 50 "Volume of the small picture.";
    };
    sound = {
      quality = selection ["High"] "Quality of the sound, or null for the choice made in the game.";
      headphones = switch true "Sounds have a direction in stereo headphones, 3D Headphones in the menu.";
      visualize = switch true "Steps, shots and chests appear as symbols around the reticle.";
      visualizePriority = choice ["All" "HighPriority"] "All" "Which sounds appear: all of them or steps, vehicles, shots and healing.";
      newHitSounds = switch true "The present sounds of a hit instead of the older ones.";
      background = choice ["Off" "NotificationsOnly" "AllSounds"] "NotificationsOnly" "What is heard while another window has the focus.";
    };
    subtitles = {
      enable = switch true "Speech has subtitles.";
      size = choice ["ExtraSmall" "Small" "Medium" "Large" "ExtraLarge"] "Medium" "Size of the subtitles.";
    };
    voice = {
      partners = choice ["Everybody" "FriendsAndTeammates" "FriendsTeamConnections" "FriendsOnly" "Nobody"] "Everybody" "Who can talk with the player.";
      method = choice ["OpenMic" "PTT"] "PTT" "The microphone is always open or needs a long press.";
    };
  };
  interface = {
    language = selection ["English"] "Language of the game, or null for the choice made in the game.";
    display = {
      scale = number 0.25 1.5 1 "Size of the displays on the screen.";
      viewerCount = switch true "Shows how many players watch.";
      hideMaterials = switch false "Materials appear only in the build mode.";
      bothQuickbars = switch true "Weapons and pieces are shown together.";
      quickbarKeys = switch true "Every slot shows its key.";
    };
    map = {
      pickups = choice ["Common" "Uncommon" "Rare" "Epic" "Legendary" "Mythic"] "Rare" "From which rarity the map shows items.";
      circular = switch false "The small map is round.";
      rotate = switch false "The small map turns with the player.";
    };
    reticle = {
      damageNumbersScale = number 0.25 1.25 1 "Size of the damage numbers.";
      damageNumbers = choice ["List" "Cumulative" "CumulativeAndList"] "Cumulative" "How the damage of a hit is shown.";
      spreadFirstPerson = switch true "The reticle shows the spread in the first person.";
      spreadThirdPerson = switch true "The reticle shows the spread in the third person.";
      recoilFirstPerson = switch true "The reticle shows the recoil in the first person.";
      recoilThirdPerson = switch true "The reticle shows the recoil in the third person.";
      pullRecoil = switch true "Aiming against the recoil moves the reticle back first.";
      changeColorOnEnemy = switch false "The reticle has another color on an enemy.";
      enemyColor = choice ["Red" "Orange" "Yellow" "Green" "Cyan" "Blue" "Purple" "Magenta"] "Red" "That color.";
    };
  };
  accessibility = {
    color = {
      mode = choice ["Off" "Deuteranope" "Protanope" "Tritanope"] "Off" "Colors for a color vision deficiency.";
      strength = number 0 10 5 "Strength of these colors.";
    };
    chat = {
      readAloud = switch false "Messages are read aloud.";
      dictation = switch false "Messages can be dictated.";
    };
  };
  privacy = {
    names = {
      hideOwn = switch false "Other players do not see the name.";
      hideOthers = switch false "The names of other players are hidden.";
    };
    emotes = {
      confrontational = choice ["Anyone" "FriendsInParty" "LocalOnly"] "FriendsInParty" "Whose mocking emotes are shown.";
    };
  };
  controller = {
    input = {
      invert = switch false "A stick moved up looks down.";
      autoRun = switch true "Two presses of the left stick start to run without holding it.";
      buildImmediately = switch false "The button of a piece builds it at once.";
      vibration = switch true "The controller vibrates.";
      aimAssist = switch true "The game helps to aim with a controller.";
      editPressDuration = number 0 1 0.2 "Seconds until a press starts an edit.";
      slidePressDuration = number 0 1 0.15 "Seconds until a press starts to slide.";
    };
    sensitivity = {
      building = number 0.1 3 1 "Factor of the sensitivity in the build mode.";
      editing = number 0.1 3 1 "Factor of the sensitivity in the edit mode.";
      firstPerson = number 0.1 3 1 "Factor of the sensitivity in the first person.";
    };
  };
}
