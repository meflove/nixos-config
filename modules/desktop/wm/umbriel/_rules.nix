_: let
  floating = appId: width: height: {
    match.app_id = "^${appId}$";
    default_floating = true;
    default_floating_size_px = {inherit width height;};
  };

  windowOpacity = 0.85;

  opaqueApps = [
    "^mpv$"
    # "^steam_app_.*$"
  ];
in
  [
    {opacity = windowOpacity;}
  ]
  ++ [
    # Blur transparent windows over the cached wallpaper blur.
    {
      blur = true;
      blur_popups = true;
      blur_optimized = false;
    }

    # Floating utilities
    (floating "com[.]free[.]clipse" 900 650)
    (floating "com[.]free[.]otter-launcher" 700 600)
    (floating "com[.]free[.]fsel" 600 500)
    (floating "com[.]free[.]nasctui" 700 600)
    (floating "com[.]free[.]bluetui" 900 750)

    # Noctalia owns its settings window and share picker as floating panels.
    (floating "dev[.]noctalia[.]Noctalia" 1020 900)
    (floating "dev[.]noctalia[.]UmbrielSharePicker" 800 600)

    # Workspace placement
    {
      match.app_id = "^zen-.*$";
      default_workspace = "BROWSER";
    }
    {
      match.app_id = ["^com[.]ayugram[.]desktop$" "^soundcloud-desktop$"];
      default_workspace = "COMMUNICATION";
    }
    {
      match.app_id = "^steam$";
      default_workspace = "GAMES";
    }
    {
      match.app_id = "^com[.]obsproject[.]Studio$";
      default_workspace = "OBS";
    }

    # Blobdrop
    {
      match.title = "^Blobdrop$";
      default_floating = true;
    }

    # Picture-in-Picture
    {
      match.app_id = "^zen";
      match.title = "^Picture-in-Picture$";
      default_floating = true;
      default_maximize = false;
      default_position = {
        x = 20;
        y = 23;
        anchor = "bottom_right";
      };
    }

    # Fullscreen applications
    {
      match.app_id = "^swayimg$";
      default_floating = true;
      default_fullscreen = true;
    }
    {
      match.app_id = "^ayugram$";
      match.title = "^Media viewer$";
      default_floating = true;
      default_fullscreen = true;
    }

    # Steam notification toasts
    {
      match.app_id = "^steam$";
      match.title = "^notificationtoasts_.+_desktop$";
      default_focused = false;
      default_position = {
        x = 10;
        y = 10;
        anchor = "bottom_right";
      };
      corner_radius = 4;
    }
  ]
  ++ map (appId: {
    match.app_id = appId;
    opacity = 1.0;
  })
  opaqueApps
