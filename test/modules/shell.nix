{
  perSystem =
    {
      pkgs,
      config,
      ...
    }:
    {
      devShells.default = pkgs.mkShell {
        name = "wrapper-parts-devshell";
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
