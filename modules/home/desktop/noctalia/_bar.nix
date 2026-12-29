{lib, ...}: let
  mkCapsuleGroup = id: accordion: accordion_direction: members: {
    inherit id accordion accordion_direction members;
    enabled = true;
    border_width = 1.0;
    fill = "surface_container";
    opacity = 1.0;
    padding = 6.0;
  };
  mkStaticGroup = id: mkCapsuleGroup id false "end";
  mkAccordionGroup = id: mkCapsuleGroup id true "start";

  # Keep accordion anchors fixed-width (peek = false) so moving onto unfolded
  # members never shrinks the capsule and drops hover.
  mkStaticWidget = type: extra:
    {
      inherit type;
      peek = false;
      show_label = false;
    }
    // extra;
  mkPeekWidget = type: extra:
    {
      inherit type;
      peek = true;
      glyph_position = "after";
    }
    // extra;
in {
  programs.noctalia.settings = {
    bar.default = {
      capsule = true;
      thickness = 26;
      margin_ends = 48;
      background_opacity = 0.6;
      start = ["workspaces" "privacy" "group:g5"];
      center = ["media" "clock"];
      end = [
        "lock_keys"
        "tray"
        "notifications"
        "clipboard"
        "screen_recorder"
        "group:g4"
        "group:g1"
        "group:g6"
        "group:g2"
        "group:g3"
      ];
      capsule_group = [
        (mkStaticGroup "g1" ["bluetooth" "udiskie"])
        (mkAccordionGroup "g2" ["volume" "brightness"])
        (mkAccordionGroup "g3" ["session" "control-center"])
        (mkAccordionGroup "g4" ["network" "network_tx" "network_rx"])
        (mkCapsuleGroup "g5" true "end" ["nix-monitor" "cpu" "ram" "temp"])
        (mkAccordionGroup "g6" ["battery" "power_profile"])
      ];
    };

    widget =
      {
        clock = {
          type = "clock";
          format = "{:%H:%M %a, %b %d}";
        };
        media = {
          type = "media";
          hide_when_no_media = true;
          hide_when_idle = true;
          circular_album_art = true;
          art_size = 16;
          title_scroll = "while_playing";
        };
        tray = {
          type = "tray";
          drawer = true;
          drawer_columns = 3;
        };
        bluetooth = mkPeekWidget "bluetooth" {hide_when_no_connected_device = true;};
        battery = mkStaticWidget "battery" {
          display_mode = "glyph";
          show_label = true;
          label_content = "percent";
        };
        privacy = {
          type = "privacy";
          hide_inactive = true;
        };
        screen_recorder.type = "noctalia/screen_recorder:recorder";
        udiskie = {
          type = "aristides/udiskie:status";
          hide_when_empty = true;
          show_count = true;
        };
        lock_keys = {
          display = "full";
          hide_when_off = true;
        };
        nix-monitor = {
          type = "avivbintangaringga/nix-monitor:nix-monitor";
          show_text = false;
        };
      }
      // lib.genAttrs ["volume" "brightness" "network"] (type: mkStaticWidget type {})
      // lib.genAttrs ["network_tx" "network_rx" "cpu" "ram" "temp"] (_: {
        visualization = "none";
      });
  };
}
