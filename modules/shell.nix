{
  perSystem =
    {
      pkgs,
      config,
      ...
    }:
    {
      devShells.default = pkgs.mkShell {
        name = "lix-quick-install-action-devshell";
        packages = [
          pkgs.nixfmt
          pkgs.nil
          pkgs.npins
          pkgs.just
          pkgs.treefmt
        ];
      };
    };
}
