{inputs, ...}: {
  perSystem = {pkgs, ...}: {
    checks.user-smoke = pkgs.testers.runNixOSTest {
      name = "user-smoke";
      nodes.machine = {
        imports = with inputs.self.modules.nixos; [
          user
        ];
      };
      testScript = ''
        machine.wait_for_unit("multi-user.target")
        machine.succeed("id rebiz")
        machine.succeed("groups rebiz | grep -q wheel")
      '';
    };
  };
}
