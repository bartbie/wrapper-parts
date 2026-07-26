{ lib, config, ... }:
let
  version = config.deps.base.version or null;
in
{
  version = lib.mkDefault (
    lib.warnIf (version == null)
      "wrapper-parts: ${config.name or "[no name set]"}: base has no version, using \"0\""
      (if version == null then "0" else version)
  );
}
