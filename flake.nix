{
  outputs =
    _:
    let
      this = ./modules;
    in
    {
      modules.dream2nix.default = this;
      modules.dream2nix.wrapper-parts = this;
    };
}
