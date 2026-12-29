{lib, ...}: {
  programs.umbriel.settings.keybinds =
    {
      # Apps / launcher
      "Mod+Return" = {
        action = "spawn kitty --single-instance --instance-group=1";
        repeat = false;
      };
      "Mod+D" = {
        action = "spawn noctalia msg panel-toggle launcher";
        repeat = false;
      };
      "Mod+B" = {
        action = "spawn brave-origin --new-window";
        repeat = false;
      };
      "Mod+E" = {
        action = "spawn thunar";
        repeat = false;
      };
      "XF86Calculator" = {
        action = "spawn noctalia msg panel-toggle yuuto/calculator:panel";
        repeat = false;
      };

      # Session / misc
      "Mod+Q" = {
        action = "window-close";
        repeat = false;
      };
      "Mod+Shift+Delete" = {
        action = "window-kill";
        repeat = false;
      };
      "Mod+Alt+L" = {
        action = "spawn noctalia msg session lock";
        repeat = false;
      };
      "Mod+Ctrl+L" = {
        action = "session-lock";
        repeat = false;
      };
      "Mod+Shift+Q" = {
        action = "spawn noctalia msg panel-toggle session";
        repeat = false;
      };
      "Mod+Shift+P" = {
        action = "spawn noctalia msg dpms-off";
        repeat = false;
      };
      "Mod+Shift+Escape" = {
        action = "shortcuts-inhibit-toggle";
        allow_when_inhibited = true;
        repeat = false;
      };
      "Mod+Slash" = "cheatsheet-toggle";
      "Ctrl+Alt+Delete" = "session-quit";

      # Window state
      "Mod+T" = {
        action = "window-toggle-floating";
        repeat = false;
      };
      "Mod+P" = {
        action = "window-toggle-pinned";
        repeat = false;
      };
      "Mod+F" = {
        action = "window-toggle-fullscreen";
        repeat = false;
      };
      "Mod+Shift+F" = {
        action = "window-toggle-windowed-fullscreen";
        repeat = false;
      };
      "Mod+M" = {
        action = "window-toggle-maximize";
        repeat = false;
      };
      "Mod+Shift+M" = {
        action = "window-toggle-maximize-to-edges";
        repeat = false;
      };
      "Mod+C" = "window-center";
      "Mod+Shift+C" = "column-center";
      "Mod+R" = "window-cycle-primary-extent";
      "Mod+Shift+R" = "window-cycle-primary-extent-back";
      "Mod+Alt+R" = "window-cycle-secondary-extent";
      "Mod+Alt+Shift+R" = "window-cycle-secondary-extent-back";
      "Mod+Comma" = "window-consume-or-expel-left";
      "Mod+Period" = "window-consume-or-expel-right";
      "Mod+Ctrl+Comma" = "window-consume-from-left";
      "Mod+Ctrl+Period" = "window-consume-from-right";
      "Mod+Minus" = "window-modify-primary-extent -0.1";
      "Mod+Equal" = "window-modify-primary-extent +0.1";
      "Mod+Shift+Minus" = "window-modify-secondary-extent -0.1";
      "Mod+Shift+Equal" = "window-modify-secondary-extent +0.1";
      "Mod+Shift+Underscore" = "window-modify-secondary-extent -0.1";
      "Mod+Shift+Plus" = "window-modify-secondary-extent +0.1";

      # Focus / move — native to both scrolling and dwindle, no per-layout scripting needed
      "Mod+H" = "window-focus-left";
      "Mod+L" = "window-focus-right";
      "Mod+J" = "window-focus-down";
      "Mod+K" = "window-focus-up";
      "Mod+Shift+H" = "column-move-left";
      "Mod+Shift+L" = "column-move-right";
      "Mod+Shift+J" = "window-move-down";
      "Mod+Shift+K" = "window-move-up";
      "Mod+Ctrl+J" = "window-move-to-workspace-next";
      "Mod+Ctrl+K" = "window-move-to-workspace-previous";
      "Mod+Ctrl+Down" = "window-move-to-workspace-next";
      "Mod+Ctrl+Up" = "window-move-to-workspace-previous";
      "Mod+BackSpace" = "workspace-focus-last";

      "Mod+Tab" = "workspace-set-layout toggle";
      "Alt+Tab" = "window-switcher-hold";
      "Alt+Shift+Tab" = "window-switcher-hold reverse";
      "Mod+O" = {
        action = "overview-toggle";
        repeat = false;
      };
      "Mod+Shift+O" = {
        action = "overview-toggle spread";
        repeat = false;
      };

      # Effects
      "Mod+Alt+E" = {
        action = "effect-border-toggle";
        repeat = false;
      };
      "Mod+Shift+E" = {
        action = "effect-border-set audio";
        repeat = false;
      };
      "Mod+Ctrl+E" = {
        action = "effect-border-reset";
        repeat = false;
      };

      # Dynamic screencast target switching submap (Mod+Alt+C)
      "Mod+Alt+C" = {
        action = "submap screencast";
        repeat = false;
      };
      "submap[screencast],W" = {
        action = "screencast-set-window";
        submap = "reset";
        repeat = false;
      };
      "submap[screencast],O" = {
        action = "screencast-set-output";
        submap = "reset";
        repeat = false;
      };
      "submap[screencast],F" = {
        action = "screencast-follow-window";
        submap = "reset";
        repeat = false;
      };
      "submap[screencast],M" = {
        action = "screencast-follow-output";
        submap = "reset";
        repeat = false;
      };
      "submap[screencast],S" = {
        action = "screencast-follow-stop";
        submap = "reset";
        repeat = false;
      };
      "submap[screencast],X" = {
        action = "screencast-clear";
        submap = "reset";
        repeat = false;
      };
      "submap[screencast],Escape" = "submap reset";

      # Outputs
      "Mod+Shift+Left" = "output-focus-left";
      "Mod+Shift+Right" = "output-focus-right";
      "Mod+Shift+Up" = "output-focus-up";
      "Mod+Shift+Down" = "output-focus-down";
      "Mod+Ctrl+Shift+Left" = "window-move-to-output-left";
      "Mod+Ctrl+Shift+Right" = "window-move-to-output-right";
      "Mod+Ctrl+Shift+Up" = "window-move-to-output-up";
      "Mod+Ctrl+Shift+Down" = "window-move-to-output-down";

      # Scratchpad
      "Mod+Shift+Space" = {
        action = "window-toggle-scratchpad special";
        repeat = false;
      };
      "Mod+Space" = "scratchpad-toggle special";
      "Mod+Grave" = "scratchpad-focus-next special";
      "Mod+Alt+D" = "scratchpad-toggle communication";
      "Mod+Alt+M" = "scratchpad-toggle music";
      "Mod+Alt+T" = "scratchpad-toggle todo";
      "Ctrl+Shift+Escape" = "scratchpad-toggle sysmon";

      # Screenshots
      "Print" = {
        action = "spawn noctalia msg screenshot-region";
        repeat = false;
      };
      "Ctrl+Print" = {
        action = "spawn noctalia msg screenshot-fullscreen";
        repeat = false;
      };
      "Shift+Print" = {
        action = "spawn noctalia msg screenshot-annotate";
        repeat = false;
      };

      # Media / volume / brightness (safe on lockscreen)
      "XF86AudioRaiseVolume" = {
        action = "spawn noctalia msg volume-up";
        allow_when_locked = true;
      };
      "XF86AudioLowerVolume" = {
        action = "spawn noctalia msg volume-down";
        allow_when_locked = true;
      };
      "XF86AudioMute" = {
        action = "spawn noctalia msg volume-mute";
        allow_when_locked = true;
        repeat = false;
      };
      "XF86AudioMicMute" = {
        action = "spawn noctalia msg mic-mute";
        allow_when_locked = true;
        repeat = false;
      };
      "XF86AudioNext" = {
        action = "spawn noctalia msg media next";
        allow_when_locked = true;
      };
      "XF86AudioPrev" = {
        action = "spawn noctalia msg media previous";
        allow_when_locked = true;
      };
      "XF86AudioPlay" = {
        action = "spawn noctalia msg media toggle";
        allow_when_locked = true;
        repeat = false;
      };
      "XF86AudioPause" = {
        action = "spawn noctalia msg media toggle";
        allow_when_locked = true;
        repeat = false;
      };
      "XF86MonBrightnessUp" = {
        action = "spawn noctalia msg brightness-up";
        allow_when_locked = true;
      };
      "XF86MonBrightnessDown" = {
        action = "spawn noctalia msg brightness-down";
        allow_when_locked = true;
      };

      # Scroll wheel focus & zoom
      "Mod+WheelUp" = "window-focus-left";
      "Mod+WheelDown" = "window-focus-right";
      "Mod+Shift+WheelUp" = "column-move-left";
      "Mod+Shift+WheelDown" = "column-move-right";
      "Mod+Ctrl+WheelUp" = "zoom-in";
      "Mod+Ctrl+WheelDown" = "zoom-out";
      "Mod+Ctrl+0" = "zoom-reset";
      "Mod+Ctrl+Page_Up" = "column-move-to-workspace-previous";
      "Mod+Ctrl+Page_Down" = "column-move-to-workspace-next";
    }
    // lib.listToAttrs (map (i: lib.nameValuePair "Mod+${toString i}" "workspace-switch --index ${toString i}") (lib.range 1 9))
    // lib.listToAttrs (map (i: lib.nameValuePair "Mod+Ctrl+${toString i}" "window-move-to-workspace --index ${toString i}") (lib.range 1 9))
    // lib.listToAttrs (map (i: lib.nameValuePair "Mod+Alt+${toString i}" "window-move-to-workspace-silent --index ${toString i}") (lib.range 1 9))
    // lib.listToAttrs (map (i: lib.nameValuePair "Mod+Ctrl+Shift+${toString i}" "column-move-to-workspace --index ${toString i}") (lib.range 1 9));
}
