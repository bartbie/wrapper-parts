{
  dream2nix,
  config,
  lib,
  self,
  ...
}:
{
  name = "hola";
  version = "2.12";

  deps =
    { nixpkgs, ... }:
    {
      base = nixpkgs.hello;
      empty = nixpkgs.emptyDirectory;
    };

  mkDerivation.src = config.deps.empty;

  wrapper = {
    # inherit (config.deps) base;
    args.prepend = [
      "--greeting"
      "hola"
    ];
  };
}
