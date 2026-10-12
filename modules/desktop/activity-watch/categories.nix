[
  {
    name = ["Work"];
    rule = {
      type = "regex";
      regex = "Google Docs|libreoffice|ReText";
    };
    data = {
      color = "#0F0";
      score = 10;
    };
  }
  {
    name = ["Work" "Programming"];
    rule = {
      type = "regex";
      regex = "GitHub|Stack Overflow|BitBucket|Gitlab|vim|Spyder|kate|Ghidra|Scite|github\\.com|gitlab\\.com|codeberg\\.org|stackoverflow\\.com|tangled\\.org|tngl\\.sh";
    };
  }
  {
    name = ["Work" "Programming" "ActivityWatch"];
    rule = {
      type = "regex";
      regex = "ActivityWatch|aw-";
      ignore_case = true;
    };
  }
  {
    name = ["Work" "Image"];
    rule = {
      type = "regex";
      regex = "GIMP|Inkscape";
    };
  }
  {
    name = ["Work" "Video"];
    rule = {
      type = "regex";
      regex = "Kdenlive";
    };
  }
  {
    name = ["Work" "Audio"];
    rule = {
      type = "regex";
      regex = "Audacity";
    };
  }
  {
    name = ["Work" "3D"];
    rule = {
      type = "regex";
      regex = "Blender";
    };
  }
  {
    name = ["Work" "Programming" "Terminal"];
    rule = {
      type = "regex";
      regex = "kitty|ghostty|konsole|alacritty|wezterm|foot";
      select_keys = ["app"];
      priority = 35;
    };
    data.color = "#94A3B8";
  }
  {
    name = ["Work" "Programming" "NixOS"];
    rule = {
      type = "regex";
      regex = "nixos|nixpkgs|nix-community|home-manager|nix-darwin|nix-shell|\\.nix\\b|\\bNUR\\b|nix\\.dev";
      ignore_case = true;
      select_keys = ["title" "url"];
      priority = 65;
    };
    data.color = "#38BDF8";
  }
  {
    name = ["Work" "Programming" "AI"];
    rule = {
      type = "regex";
      regex = "Claude Code|Claude|opencode|ChatGPT|Gemini|anthropic|ollama|open-webui|openai";
      ignore_case = true;
      select_keys = ["title" "url"];
      priority = 70;
    };
    data.color = "#C084FC";
  }
  {
    name = ["Media"];
    rule.type = "none";
    data.color = "#F33";
  }
  {
    name = ["Media" "Games"];
    rule = {
      type = "regex";
      regex = "Minecraft|RimWorld";
    };
    data.color = "#F80";
  }
  {
    name = ["Media" "Video"];
    rule = {
      type = "regex";
      regex = "YouTube|Plex|VLC";
    };
    data.color = "#F33";
  }
  {
    name = ["Media" "Social Media"];
    rule = {
      type = "regex";
      regex = "reddit|Facebook|Twitter|Instagram|devRant";
      ignore_case = true;
    };
    data.color = "#FCC400";
  }
  {
    name = ["Media" "Music"];
    rule = {
      type = "regex";
      regex = "Spotify|Deezer|SoundCloud|Bandcamp";
      ignore_case = true;
    };
    data.color = "#A8FC00";
  }
  {
    name = ["Media" "Web"];
    rule = {
      type = "regex";
      regex = "^zen-beta$|^firefox$|^chromium$|^google-chrome$|^brave-browser$|^librewolf$|^https?://";
      select_keys = ["app" "url"];
      priority = 5;
    };
    data.color = "#8B95A5";
  }
  {
    name = ["Comms"];
    rule.type = "none";
    data.color = "#9FF";
  }
  {
    name = ["Comms" "IM"];
    rule = {
      type = "regex";
      regex = "Messenger|Telegram|Signal|WhatsApp|Rambox|Slack|Riot|Element|Discord|Nheko|NeoChat|Mattermost|ayugram";
    };
  }
  {
    name = ["Comms" "Email"];
    rule = {
      type = "regex";
      regex = "Gmail|Thunderbird|mutt|alpine";
    };
  }
  {
    name = ["Uncategorized"];
    rule.type = "none";
    data.color = "#CCC";
  }
]
