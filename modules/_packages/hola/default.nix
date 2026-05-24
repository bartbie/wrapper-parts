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
    };

  wrapper = {
    # inherit (config.deps) base;
    args.prepend = [
      "--greeting"
      "hola"
    ];
  };
}
