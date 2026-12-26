{inputs, ...}: {
  perSystem = {pkgs, ...}: {
    checks.user-smoke = pkgs.testers.runNixOSTest {
      name = "user-smoke";
      nodes = {
        machine = {
          imports = with inputs.self.modules.nixos; [
            user
          ];
        };
        mutable = {
          imports = [
            inputs.preservation.nixosModules.default
            inputs.self.modules.nixos.user
            inputs.self.modules.nixos.persistence
          ];
          myConfig.user.mutable = true;
        };
      };
      testScript = ''
        start_all()

        machine.wait_for_unit("multi-user.target")
        machine.succeed("id rebiz")
        machine.succeed("groups rebiz | grep -q wheel")

        mutable.wait_for_unit("multi-user.target")
        mutable.wait_for_unit("persist-mutable-users.path")
        mutable.succeed("id rebiz")
        mutable.succeed("echo 'rebiz:testpass' | chpasswd")
        mutable.wait_until_succeeds("cmp -s /etc/shadow /persistent/etc/shadow")
        mutable.succeed("test \"$(stat -c '%a:%G' /persistent/etc/shadow)\" = '640:shadow'")
      '';
    };
  };
}
