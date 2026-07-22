{ config, ... }:
# Collision coverage: exeName is also the binary linktree links in.
# Shell variant deliberately - makeShellWrapper's `>` follows the symlink into
# the store; makeBinaryWrapper survives only because ld unlinks first.
{
  name = "hello";
  version = "2.12";

  deps =
    { nixpkgs, ... }:
    {
      base = nixpkgs.hello;
    };

  wrapper = {
    variant = "shell";
    outputsToLink = [ "out" ];
    args.prepend = [
      "--greeting"
      "collided"
    ];
  };
}
