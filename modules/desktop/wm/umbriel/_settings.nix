{
  config,
  lib,
  host,
  inputs,
  ...
}: let
  c = config.lib.stylix.colors.withHashtag;
  monitors = import ../_monitors.nix {inherit lib;};

  workspacesByOutput = {
    "DP-1" = ["BROWSER" "GAMES" "OBS"];
    "HDMI-A-1" = ["COMMUNICATION"];
  };
in {
  include = {
    optional.files = [
      "inline.toml"
    ];
  };
  general = {
    xwayland = true;
    mod_key = "Super";
    show_cheatsheet = false;

    autostart = [
      (lib.getExe config.programs.zen-browser.package)
      (lib.getExe inputs.ayugram-desktop.packages.${host.system}.default)
    ];
  };

  # Layout coordinates must overlap for the pointer to cross outputs.
  output = lib.mapAttrs (
    name: cfg:
      cfg
      // lib.optionalAttrs (workspacesByOutput ? ${name}) {
        workspaces = workspacesByOutput.${name};
      }
  ) (monitors.umbriel (host.monitors or []));

  workspace = [
    {
      name = "COMMUNICATION";
      output = "HDMI-A-1";
    }
    {
      name = "BROWSER";
      output = "DP-1";
    }
    {
      name = "GAMES";
      output = "DP-1";
    }
    {
      name = "OBS";
      output = "DP-1";
    }
  ];

  input = {
    keyboard = {
      layout = "us,ru";
      options = "grp:caps_toggle";
      numlock_toggle = true;
      repeat_delay = 250;
      repeat_rate = 35;
    };

    mouse = {
      accel_profile = "adaptive";
      natural_scroll = false;
      sensitivity = 0.0;
      scroll_wheel_step = 60;
    };

    focus.follows_mouse = "always";

    cursor = {
      theme = config.stylix.cursor.name;
      size = config.stylix.cursor.size;
      hardware_cursor = true;
      follows_focus = false;
      hide_when_typing = true;
      hide_timeout_ms = 5000;
    };
  };

  layout = {
    gap = 8;

    struts = {
      left = 12;
      right = 12;
      top = 12;
      bottom = 12;
    };

    extent_presets = [0.5 0.6 0.7 1.0];

    scrolling = {
      default_extent_fraction = 0.5;
      center_focused = "never";
      center_underfull_strip = true;
    };
  };

  appearance = {
    prefer_no_csd = true;
    border_width = 3;
    outer_border_width = 0;
    corner_radius = 12;

    # Fullscreen windows stay opaque and ignore the blanket opacity rule.
    opaque_fullscreen = true;

    blur = {
      enabled = true;
      optimized = true;
      passes = 3;
      radius = 3;
      noise = 0.02;
      saturation = 1.1;
      brightness = 0.88;
      contrast = 0.84;
    };

    shadow = {
      enabled = true;
      softness = 30;
      offset_x = 0;
      offset_y = 0;
    };
  };

  colors = {
    background = c.base01;
    text_primary = c.base05;
    text_muted = c.base04;
    accent_primary = c.magenta;
    accent_secondary = c.brown;
    warning = c.base0A;
    error = c.base08;
    insert_hint = c.base01 + "CC";
    backdrop = c.base00;
    shadow = c.base00 + "70";

    border = {
      focused = c.magenta;
      unfocused = c.base00;
      outer = c.base00;
    };

    overview = {
      background_tint = c.base00 + "30";
      workspace_background = c.base00;
      badge = c.magenta;
    };
  };
  animation = let
    duration_ms = 125;
  in {
    enabled = true;
    curve = "snappy";
    inherit duration_ms;

    windows_in = {
      enabled = true;
      inherit duration_ms;
      curve = "ease";
      style = "popin";
    };

    windows_out = {
      enabled = true;
      inherit duration_ms;
      curve = "easeout";
    };

    windows_move = {
      enabled = true;
      inherit duration_ms;
      curve = "linear";
    };

    workspaces = {
      enabled = true;
      inherit duration_ms;
      curve = "ease";
    };

    overview = {
      enabled = true;
      inherit duration_ms;
      curve = "ease";
    };

    dim_unfocused = {
      enabled = true;
      inherit duration_ms;
      curve = "linear";
    };

    layers = {
      enabled = true;
      inherit duration_ms;
      curve = "ease";
    };
  };

  # animation = {
  #   windows_in = {
  #     duration_ms = 150;
  #     curve = "0.16,1,0.3,1";
  #   };
  #
  #   windows_out = {
  #     duration_ms = 150;
  #     curve = "0.16,1,0.3,1";
  #   };
  #
  #   windows_move.curve = "spring:0.76,700";
  #   windows_resize.curve = "spring:0.76,700";
  #   border.curve = "spring:0.76,700";
  #
  #   workspaces = {
  #     duration_ms = 150;
  #     curve = "0.16,1,0.3,1";
  #   };
  # };

  effects = {
    preset."accent-pulse" = {
      kind = "border";
      shader = "${inputs.umbriel-shaders}/border/accent-pulse/shader-audio.glsl";
      palette = true;
      padding = 24;
      speed = 1.0;

      light = {
        spread = 48;
        intensity = 1.2;
        threshold = 0.4;
      };
    };

    border = "accent-pulse";
  };
  overview.zoom = 0.75;

  window_rule = import ./_rules.nix {};
  layer_rule = import ./_layer-rules.nix {};

  environment.SLURP_ARGS = "-b ${c.base00}CC -c ${c.base0F}FF -B ${c.base02}CC";
}
