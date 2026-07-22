{ config, lib, ... }:
# preScript, env.vars, prependPath coverage. Wraps `env` to dump the result.
{
  name = "shalom";
  version = "1.0";

  deps =
    { nixpkgs, ... }:
    {
      base = nixpkgs.coreutils;
    };

  wrapper = {
    variant = "shell";
    arg0 = "${config.deps.base}/bin/env";
    outputsToLink = [ ];

    preScript = ''
      echo "prescript ran" >&2
    '';

    env = {
      vars.WRAPPER_PARTS_TEST.value = "yes";
      prependPath = [ "${config.deps.base}/bin" ];
    };
  };
}
