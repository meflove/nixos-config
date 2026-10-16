{angl, ...}: {
  flake-file.inputs = {
    zen-browser.url = "github:0xc000022070/zen-browser-flake";
  };

  angl.desktop.zen-browser = {
    includes = [angl.desktop.icloud-keychain];

    homeManager = {
      lib,
      pkgs,
      inputs,
      ...
    }: let
      inherit (lib) flattenAttrsDot;
      search = import ./_search-engines.nix {inherit pkgs;};
      extensions = import ./_extensions.nix {inherit lib pkgs;};
      spaces = import ./_spaces.nix;
      mods = import ./_mods.nix {inherit lib;};
    in {
      imports = [inputs.zen-browser.homeModules.default];

      programs.zen-browser = {
        enable = true;
        setAsDefaultBrowser = true;

        nativeMessagingHosts = [pkgs.firefoxpwa];

        policies = {
          AutofillAddressEnabled = true;
          AutofillCreditCardEnabled = true;
          DisableAppUpdate = true;
          DisableFeedbackCommands = true;
          DisableFirefoxStudies = true;
          DisablePocket = true; # save webs for later reading
          DisableTelemetry = true;
          DontCheckDefaultBrowser = true;
          OfferToSaveLogins = false;
          PasswordManagerEnabled = false;
          PDFjs.Enabled = false;
          PictureInPicture.Enabled = true;
          ShowHomeButton = false;
          EnableTrackingProtection = {
            Value = true;
            Locked = true;
            Cryptomining = true;
            Fingerprinting = true;
            EmailTracking = true;
          };
          FirefoxHome = {
            Pocket = false;
            Snippets = false;
          };
          SearchEngines = {
            Default = "Google";
            Remove = [
              "Qwant"
              "Ecosia"
              "Amazon.com"
              "Bing"
              "DuckDuckGo"
              "DuckDuckGo Lite"
              "eBay"
              "MetaGer"
              "Mojeek"
              "SearXNG - searx.be"
              "StartPage"
              "Twitter"
              "Wikipedia"
              "Wikipedia (en)"
            ];
          };
          ExtensionSettings = {
            "*" = {
              installation_mode = "allowed";
            };
          };
          GenerativeAI = {
            Enabled = false;
            Chatbot = false;
            LinkPreviews = false;
            TabGroups = false;
            Locked = false;
          };

          HardwareAcceleration = true;
        };

        profiles = {
          "angeldust" = {
            inherit search;
            inherit extensions;
            inherit (spaces) spaces pins liveFolders;
            inherit (mods) mods;
            pinsForce = false;
            spacesForce = true;
            # sine = {
            #   enable = true;
            #   inherit (mods) mods;
            # };

            settings =
              flattenAttrsDot {
                media = {
                  hardware-video-decoding.force-enabled = true;
                  av1.enabled = true;
                };
                gfx.x11-egl.force-enabled = true;
                widget = {
                  transparent-windows = false;
                  dmabuf.force-enabled = true;
                };
                browser.nova.enabled = true;

                zen = {
                  workspaces.continue-where-left-off = true;
                  pinned-tab-manager.restore-pinned-tabs-to-pinned-url = false;
                  widget.linux.transparency = false;
                  welcome-screen.seen = true;
                  theme.gradient = true;
                };

                apz = {
                  overscroll.enabled = true;
                };
                general = {
                  smoothScroll = {
                    msdPhysics = {
                      continuousMotionMaxDeltaMS = 12;
                      motionBeginSpringConstant = 600;
                      regularSpringConstant = 650;
                      slowdownMinDeltaMS = 25;
                      slowdownMinDeltaRatio = "2";
                      slowdownSpringConstant = 250;
                    };
                    currentVelocityWeighting = "1";
                    stopDecelerationWeighting = "1";
                  };
                };
                mousewheel = {
                  default.delta_multiplier_y = 300;
                };
              }
              // mods.mods-settings // {"general.smoothScroll" = true;};
          };
        };
      };
    };
  };
}
