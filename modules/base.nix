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
      description = ''
        The package being wrapped. Supplies the defaults for
        {option}`wrapper.arg0` and {option}`mkDerivation.src`, so the wrapper
        inherits both its main program and, through
        {option}`wrapper.outputsToLink`, its outputs.

        ::: {.note}
        Defaults to `deps.base` where declared, which is the usual way to set
        it.
        :::
      '';
      example = lib.literalExpression "config.deps.base";
    };

    exeName = lib.mkOption {
      type = types.nonEmptyStr;
      default = config.name;
      defaultText = lib.literalExpression "config.name";
      description = ''
        Name of the wrapper executable under `$out/bin`.

        ::: {.note}
        The wrapper takes precedence over a same-named binary linked in by
        {option}`wrapper.outputsToLink`.
        :::
      '';
      example = "custom-name";
    };

    arg0 = lib.mkOption {
      type = types.nonEmptyStr;
      default = lib.getExe base;
      defaultText = lib.literalExpression "lib.getExe config.wrapper.base";
      description = ''
        The executable the wrapper ultimately runs, passed as its first
        argument.

        ::: {.note}
        Defaulting to {option}`wrapper.base`'s main program requires
        `meta.mainProgram` on it. Set explicitly to wrap a different binary
        out of the same package.
        :::
      '';
      example = lib.literalExpression ''lib.getExe' config.deps.base "gio"'';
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
        # base's list names its own outputs, which are not ours. Everything
        # linked in is declared, so the declared set is the installable one.
        meta.outputsToInstall = config.mkDerivation.outputs;
      }
    ];
    wrapper = {
      base = lib.mkIf (config.deps ? base) (lib.mkDefault config.deps.base);
    };
  };
}
