# Gamemode overlay.
#
# Umbriel has no scripting layer: the only way to change the running session's
# compositor settings is `umbriel config-replace <path>`, which swaps the whole
# configuration file. So "gamemode" is a second complete configuration, derived
# here from _settings.nix and loaded by a keybind. Each configuration binds the
# toggle key to the *other* one, which makes the loaded file itself the toggle
# state (a compositor restart simply starts from ~/.config/umbriel/config.toml).
{
  lib,
  base,
}: let
  # The last matching window rule wins, so an appended blanket rule overrides the
  # 0.85 opacity rule in _rules.nix and makes every window opaque.
  opaque = {opacity = 1.0;};
in
  lib.recursiveUpdate base {
    # Master switch: disables every event animation, including windows_in/out.
    animation.enabled = false;

    appearance = {
      border_width = 2;
      corner_radius = 0;

      blur.enabled = false;
      shadow.enabled = false;
    };

    layout = {
      gap = 0;

      struts = {
        left = 0;
        right = 0;
        top = 0;
        bottom = 0;
      };
    };

    # Drop every shader. Umbriel compiles and runs a preset only while a selector
    # references it, so clearing all five selectors is enough — the
    # `accent-pulse` preset declaration itself stays but is never compiled. An
    # animation effect (`animation.<event>.effect`) would have to be cleared the
    # same way; the base settings do not bind one.
    effects = {
      border = "";
      window = "";
      screen = "";
      screen_cast = "";
      cursor = "";
    };

    window_rule = base.window_rule ++ [opaque];
  }
