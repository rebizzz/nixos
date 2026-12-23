{inputs, ...}: {
  perSystem = {pkgs, ...}: {
    checks.V15-boots = pkgs.testers.runNixOSTest {
      name = "V15-boots";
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
