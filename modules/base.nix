{
  dream2nix,
  lib,
  config,
  ...
}:
let
  inherit (lib) types;
  inherit (config) wrapper;
  inherit (wrapper) base;
in
{
  imports = [
    dream2nix.modules.dream2nix.mkDerivation
  ];

  options.wrapper = {
    base = lib.mkOption {
      type = types.package;
    };

    exeName = lib.mkOption {
      type = types.nonEmptyStr;
      default = config.name;
    };

    arg0 = lib.mkOption {
      type = types.nonEmptyStr;
      default = lib.getExe base;
    };

    outputsToLink = lib.mkOption {
      type = types.listOf types.str;
      default = [
        "out"
        "man"
      ];
      description = ''
        Outputs of wrapper.src to symlink (via linktree) into the matching
        outputs of this derivation. Empty list skips symlinking entirely.
      '';
      example = [
        "out"
        "man"
      ];
    };
  };
  config = {
    public.passthru.unwrapped = config.mkDerivation.passthru.unwrapped;
    mkDerivation = lib.mkMerge [
      {
        passthru = base.passthru or { };
        meta = base.meta or { };
      }
      {
        passthru = {
          inherit (config.mkDerivation) meta;
          unwrapped = base;
        };
      }
      {
        meta.mainProgram = wrapper.exeName;
        meta.name = "${config.name}-${config.version}";
      }
    ];
    wrapper = {
      base = lib.mkIf (config.deps ? base) (lib.mkDefault config.deps.base);
    };
  };
}
