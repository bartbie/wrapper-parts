{
  lib,
  config,
  ...
}:
let
  inherit (lib) types;
  inherit (config) wrapper;

  pathType = types.pathWith { inStore = true; };

  toStringType =
    (types.coercedTo (types.oneOf [
      types.str
      pathType
      types.int
      types.float
      types.bool
    ]) builtins.toString types.str)
    // {
      description = "string and select types (numbers, boolean, and path) convertible to it";
    };

  EnvVarType = types.submodule ({
    options = {
      action = lib.mkOption {
        type = lib.types.enum [
          "unset"
          "set"
          "set-default"
          "prefix"
          "suffix"
        ];
        default = "set";
        example = "unset";
        description = ''
          Sets the appropriate action for the environment variable.

          * `unset`... unsets the given variable.

          * `set-default` only sets the variable with the given value if
          not already set.

          * `set` forcibly sets the variable with given value.

          * `prefix` and `suffix` prepends and appends the environment
          variable containing a given separator-delimited list of values
          respectively. It requires the `value` to be a list of string and a
          `separator` value.
        '';
      };

      value = lib.mkOption {
        type = with lib.types; either toStringType (listOf toStringType);
        example = "HELLO THERE";
        description = ''
          The value of the variable that is holding.

          ::: {.note}
          It accepts a list of values only for `prefix` and `suffix` action.
          :::
        '';
      };

      separator = lib.mkOption {
        type = lib.types.str;
        default = ":";
        example = ";";
        description = ''
          Separator used to create a character-delimited list of the
          environment variable holding a list of values.

          ::: {.note}
          Only used for `prefix` and `suffix` action.
          :::
        '';
      };
    };
  });
in
{
  options.wrapper = {
    env = lib.mkOption {
      default = { };
      description = ''
        Environment the wrapper sets up before handing off to
        {option}`wrapper.arg0`.
      '';
      type = types.submodule (
        { config, ... }:
        {
          options = {
            vars = lib.mkOption {
              type = types.attrsOf EnvVarType;
              default = { };
              description = ''
                Environment variables to act on, keyed by variable name. The
                action taken is per-variable; see
                {option}`wrapper.env.vars.<name>.action`.
              '';
              example = lib.literalExpression ''
                {
                  EDITOR.value = "nvim";
                  LD_LIBRARY_PATH = {
                    action = "prefix";
                    value = [ "''${pkgs.libGL}/lib" ];
                  };
                }
              '';
            };

            prependPath = lib.mkOption {
              type = types.listOf pathType;
              default = [ ];
              description = ''
                Store paths to put in front of `PATH`, for wrapped programs
                that shell out to others.

                ::: {.note}
                Compiles down to a `prefix` action on `PATH` in
                {option}`wrapper.env.vars`, so the two conflict if both name
                it.
                :::
              '';
              example = lib.literalExpression ''[ "''${pkgs.ffmpeg}/bin" ]'';
            };
          };
          config = lib.mkIf (config.prependPath != [ ]) {
            vars.PATH.value = lib.lists.map builtins.toString config.prependPath;
            vars.PATH.action = "prefix";
          };
        }
      );
    };

    args = {
      prepend = lib.mkOption {
        type = types.listOf toStringType;
        default = [ ];
        description = ''
          Arguments placed before the user's own, for pinning defaults the
          user can still override.
        '';
        example = lib.literalExpression ''[ "--config" ./config.conf ]'';
      };
      append = lib.mkOption {
        type = types.listOf toStringType;
        default = [ ];
        description = ''
          Arguments placed after the user's own, taking precedence wherever
          the wrapped program lets the last flag win.
        '';
        example = [
          "--name"
          "doggo"
        ];
      };
    };

    # makeWrapperArgs are unescaped, a third-party module author can take
    # advantage of that with runtime expansion values (if using the shell
    # wrapper).
    makeWrapperArgs = lib.mkOption {
      type = types.listOf types.str;
      description = ''
        A list of extra arguments to be passed as part of `makeWrapper`
        build step.
      '';
      example = [ "--inherit-argv0" ];
    };

    preScript = lib.mkOption {
      type = lib.types.lines;
      description = ''
        Script fragments to run before the main executable.

        ::: {.note}
        Setting this under the `binary` variant is an error: that wrapper has
        no `--run`. A store path variant receives it and has to handle
        `--run` itself.
        :::
      '';
      default = "";
      example = lib.literalExpression ''
        echo "HELLO WORLD!"
      '';
    };

    variant = lib.mkOption {
      type = lib.types.oneOf [
        (lib.types.enum [
          "binary"
          "shell"
        ])
        pathType
      ];
      default = "binary";
      description = ''
        Which wrapper to build. `binary` compiles a small C wrapper, `shell`
        writes a shell script, and a store path is used as the wrapper maker
        itself.

        ::: {.note}
        `binary` rejects a non-empty {option}`wrapper.preScript`, having no
        `--run` to pass it to.
        :::
      '';
      example = "shell";
    };
  };
  config = {
    wrapper.makeWrapperArgs =
      let
        mapArg' =
          name: vs:
          lib.concatStringsSep " " (
            [
              "--${name}"
            ]
            ++ (builtins.map lib.escapeShellArg vs)
          );
        mapArg = name: v: mapArg' name [ v ];
        mapArgs = name: vals: builtins.map (mapArg name) vals;

        prependArgs = mapArgs "add-flags" wrapper.args.prepend;
        appendArgs = mapArgs "append-flags" wrapper.args.append;
        # Inline so `export` reaches the wrapped program; a script file would
        # not.
        preScriptArg =
          lib.throwIf (wrapper.preScript != "" && wrapper.variant == "binary")
            ''wrapper.preScript needs wrapper.variant = "shell": the binary wrapper has no --run.''
            (lib.optional (wrapper.preScript != "") (mapArg "run" wrapper.preScript));

        envArgs = lib.mapAttrsToList (
          n: v:
          let
            separated = mapArg' v.action [
              n
              v.separator
              (lib.concatStringsSep v.separator (lib.flatten v.value))
            ];
            default = mapArg' v.action [
              n
              v.value
            ];
          in
          {
            unset = mapArg v.action n;
            prefix = separated;
            suffix = separated;
          }
          .${v.action} or default
        ) wrapper.env.vars;
      in
      envArgs ++ prependArgs ++ appendArgs ++ preScriptArg;

  };
}
