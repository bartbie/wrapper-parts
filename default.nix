# Entry point. flake.nix re-exports this, so both paths cannot drift.
# Keys namespaced by consumer convention; `lib` slots in beside `modules`.
let
  this = ./modules;
in
{
  modules.dream2nix = {
    default = this;
    wrapper-parts = this;
  };
}
