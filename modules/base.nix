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
        Outputs of {option}`mkDerivation.src` (default:
        {option}`wrapper.base`) to symlink into the matching outputs of this
        derivation, via linktree. Empty list skips symlinking.

        ::: {.note}
        An output named here that {option}`mkDerivation.src` lacks, or whose
        path is not a directory, is skipped with a warning in the build log.
        Only a linktree failure aborts the build. Note the default names
        `man`, which single-output packages will not have.
        :::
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
