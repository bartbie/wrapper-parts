{
  inputs,
  lib,
  ...
}:
let
  # Through default.nix so the suite covers the non-flake entry point.
  wrapper-parts = (import ./../..).modules.dream2nix.default;
in
{
  debug = true;
  systems = lib.systems.flakeExposed;

  flake = { inherit wrapper-parts; };

  perSystem =
    {
      pkgs,
      system,
      config,
      ...
    }:
    {
      debug = {
        inherit pkgs system;
        nixpkgs = inputs.nixpkgs.legacyPackages.${system};
      };
      _module.args = {
        pkgs = import inputs.nixpkgs { inherit system; };
      };
      packages = inputs.dream2nix.lib.importPackages {
        # All packages defined in ./packages/<name> are automatically added to the flake outputs
        # e.g., 'packages/hello/default.nix' becomes '.#packages.hello'
        projectRoot = ./.;
        # can be changed to ".git" or "flake.nix" to get rid of .project-root
        projectRootFile = "flake.nix";
        packagesDir = ./_packages;
        packageSets.nixpkgs = pkgs;
        modules = lib.flatten wrapper-parts;
      };
    };
}
