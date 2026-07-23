{ config, ... }:
let
  inherit (config.wrapper) base;
in
{
  # Opt-in on top of the default module set: the base's passthru attributes,
  # served from the wrapper. Off by default because a wrapper is not its base -
  # `passthru.unwrapped` already reaches them, one hop away.
  # unwrapped stays base.nix's to define; a base that carries one of its own
  # would otherwise collide with it.
  config.public.passthru = builtins.removeAttrs (base.passthru or { }) [ "unwrapped" ];
}
