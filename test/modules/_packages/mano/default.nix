{ ... }:
# multi-output coverage: the base carries `man`, so the default outputsToLink
# has to reach the wrapper's own outputs and meta.outputsToInstall.
# Also the base under the override check, which swaps it from outside.
{
  name = "mano";
  version = "1.0";

  deps =
    { nixpkgs, ... }:
    {
      base = import ./../../_bases.nix {
        pkgs = nixpkgs;
        name = "mano-base";
        greeting = "mano";
      };
    };

  wrapper.args.prepend = [ "--wrapped" ];
}
