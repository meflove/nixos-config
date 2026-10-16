{lib}: let
  defaults = {
    vrr = false;
    mode = null;
    position = null;
    scale = 1;
    primary = false;
    hdr = false;
    bitdepth = 8;
  };

  normalize = monitors: map (m: defaults // m) monitors;

  # "2560x1440@143.972" — the form umbriel and hyprland accept.
  formatMode = mode:
    if mode == null
    then null
    else
      "${toString mode.width}x${toString mode.height}"
      + lib.optionalString ((mode.refresh or null) != null) "@${builtins.toJSON mode.refresh}";

  primary = monitors: let
    normalized = normalize monitors;
  in
    if normalized == []
    then null
    else (lib.findFirst (m: m.primary) (builtins.head normalized) normalized).name;

  listToOutputs = render: monitors:
    lib.listToAttrs (map (m: {
        inherit (m) name;
        value = lib.filterAttrs (_: v: v != null) (render m);
      })
      (normalize monitors));
in {
  inherit primary;

  umbriel = listToOutputs (m: {
    mode = formatMode m.mode;
    inherit (m) position;
    inherit (m) scale;
    focus_at_startup = m.primary;
    vrr =
      if m.vrr
      then "always"
      else "disabled";
    hdr =
      if m.hdr
      then "auto"
      else "off";
  });

  niri = listToOutputs (m: {
    inherit (m) mode;
    inherit (m) scale;
    position =
      if m.position == null
      then null
      else {
        x = lib.elemAt m.position 0;
        y = lib.elemAt m.position 1;
      };
    variable-refresh-rate = m.vrr;
    focus-at-startup = m.primary;
  });

  hyprland = monitors:
    map (m:
      {
        output = m.name;
        mode =
          if m.mode == null
          then "highres@highrr"
          else formatMode m.mode;
        position =
          if m.position == null
          then "auto"
          else "${toString (lib.elemAt m.position 0)}x${toString (lib.elemAt m.position 1)}";
        inherit (m) scale;
        vrr =
          if m.vrr
          then 1
          else 0;
        inherit (m) bitdepth;
      }
      // lib.optionalAttrs m.hdr {
        supports_wide_color = true;
        supports_hdr = true;
      })
    (normalize monitors);
}
