_: {
  flake.modules.homeManager.aria2 = {config, ...}: let
    sessionFile = "${config.xdg.stateHome}/aria2/session.txt";
  in {
    programs.aria2 = {
      enable = true;
      systemd.enable = false;

      settings = {
        continue = true;
        max-concurrent-downloads = 3;
        split = 4;
        max-connection-per-server = 4;
        min-split-size = "1M";

        enable-dht = true;
        enable-dht6 = true;
        enable-peer-exchange = true;
        bt-enable-lpd = true;
        bt-max-peers = 100;
        bt-request-peer-speed-limit = "0";

        listen-port = "6881-6999";
        dht-listen-port = "6881-6999";

        bt-save-metadata = true;
        bt-load-saved-metadata = true;
        bt-remove-unselected-file = true;

        disk-cache = "64M";
        file-allocation = "falloc";
        enable-mmap = true;
        check-integrity = true;

        seed-ratio = 1.0;
        bt-tracker-connect-timeout = 10;
        bt-tracker-timeout = 10;

        save-session = sessionFile;
        save-session-interval = 30;
      };
    };

    xdg.stateFile."aria2/.keep".text = "";

    programs.fish.functions.aria2c = ''
      if test (count $argv) -eq 0
        set -l state_home (set -q XDG_STATE_HOME; and echo $XDG_STATE_HOME; or echo "$HOME/.local/state")
        set -l session_file "$state_home/aria2/session.txt"
        if test -s "$session_file"
          command aria2c -i "$session_file"
        else
          command aria2c -h
        end
      else
        command aria2c $argv
      end
    '';
  };
}
