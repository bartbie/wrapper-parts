{ config, ... }:
# linktree coverage: default src, so hello's `out` lands beside the wrapper.
{
  name = "saluton";
  version = "2.12";

  deps =
    { nixpkgs, ... }:
    {
      base = nixpkgs.hello;
    };

  wrapper = {
    outputsToLink = [ "out" ];
    args.prepend = [
      "--greeting"
      "saluton"
    ];
  };
}
