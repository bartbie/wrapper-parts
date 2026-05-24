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
      type = types.submodule (
        { config, ... }:
        {
          options = {
            vars = lib.mkOption {
              type = types.attrsOf EnvVarType;
            };

            prependPath = lib.mkOption {
              type = types.listOf pathType;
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
      };
      append = lib.mkOption {
        type = types.listOf toStringType;
        default = [ ];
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
        This option is only used when {option}`build.variant` is set to
        `shell`.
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
    };
  };
  config = {
    deps =
      { nixpkgs, ... }:
      {
        inherit (nixpkgs)
          runCommand
          emptyDirectory
          ;
        wrapperTools = {
          mkWrapper =
            if wrapper.variant == "binary" then
              nixpkgs.makeBinaryWrapper
            else if wrapper.variant == "shell" then
              nixpkgs.makeShellWrapper
            else
              wrapper.variant;
        };
      };

    wrapper.makeWrapperArgs =
      let
        pkgs = config.deps;

        mapArg' =
          name: vs:
          lib.join " " (
            [
              "--${name}"
            ]
            ++ (builtins.map lib.escapeShellArg vs)
          );
        mapArg = name: v: mapArg' name [ v ];
        mapArgs = name: vals: builtins.map (mapArg name) vals;

        prependArgs = mapArgs "add-flags" wrapper.args.prepend;
        appendArgs = mapArgs "append-flags" wrapper.args.append;
        preScriptArg = lib.optionals (wrapper.variant == "shell" && wrapper.preScript != "") ([
          "--run"
          (pkgs.runCommand "wrapper-script-prescript-${wrapper.exeName}" { } wrapper.preScript)
        ]);

        envArgs = lib.mapAttrsToList (
          n: v:
          let
            separated = mapArg' v.action [
              n
              v.separator
              (lib.join v.separator v.value)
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

    mkDerivation =
      let
        tools = config.deps.wrapperTools;
        wrapExe =
          if wrapper.variant == "binary" then
            "makeBinaryWrapper"
          else if wrapper.variant == "shell" then
            "makeShellWrapper"
          else
            lib.getExe tools.mkWrapper;
      in
      {
        src = lib.mkDefault config.deps.emptyDirectory;
        dontUnpack = lib.mkDefault true;
        dontConfigure = lib.mkDefault true;
        dontBuild = lib.mkDefault true;

        nativeBuildInputs = [ tools.mkWrapper ];

        installPhase =
          #sh
          ''
            echo arg0 "${wrapper.arg0}"
            echo execName "${wrapper.exeName}"
            ${wrapExe} ${wrapper.arg0} "${builtins.placeholder "out"}/bin/${wrapper.exeName}" ${lib.join " " wrapper.makeWrapperArgs}
          '';
      };
  };
}
