{
  perSystem =
    {
      pkgs,
      config,
      ...
    }:
    let
      inherit (config) packages;

      check =
        name: script:
        pkgs.runCommand "check-${name}" { } ''
          set -eu
          ${script}
          touch "$out"
        '';

      manoEnv = pkgs.buildEnv {
        name = "mano-env";
        paths = [ packages.mano ];
      };

      swappedBase = import ./_bases.nix {
        inherit pkgs;
        name = "mano-swapped";
        greeting = "swapped";
      };

      swapped =
        (packages.mano.extendModules {
          modules = [ { wrapper.base = swappedBase; } ];
        }).config.public;
    in
    {
      checks = {
        # base package's own binaries survive alongside the wrapper
        linktree = check "linktree" ''
          [ -L "${packages.saluton}/bin/hello" ] || {
            echo "bin/hello was not symlinked in by linktree" >&2
            exit 1
          }
          "${packages.saluton}/bin/saluton" | grep -qx 'saluton'
          "${packages.saluton}/bin/hello" | grep -qx 'Hello, world!'
        '';

        # exeName collides with a linked-in binary; the wrapper must win
        collision = check "collision" ''
          if [ -L "${packages.hello}/bin/hello" ]; then
            echo "bin/hello is still linktree's symlink, not the wrapper" >&2
            exit 1
          fi
          "${packages.hello}/bin/hello" | grep -qx 'collided'
        '';

        # shell variant: preScript, env.vars, prependPath
        shell-wrapper = check "shell-wrapper" ''
          env=$("${packages.shalom}/bin/shalom" 2>stderr.txt)
          grep -q '^prescript ran$' stderr.txt
          echo "$env" | grep -q '^WRAPPER_PARTS_TEST=yes$'
          echo "$env" | grep -q "^PATH=${packages.shalom.passthru.unwrapped}/bin:"
        '';

        # multi-output base: outputsToLink has to reach outputs, and outputs
        # meta.outputsToInstall, or buildEnv asks for a name that is not there
        multi-output = check "multi-output" ''
          outputs="${toString packages.mano.outputs}"
          [ "$outputs" = "out man" ] || {
            echo "wrapper declares outputs '$outputs', expected 'out man'" >&2
            exit 1
          }

          install="${toString packages.mano.meta.outputsToInstall}"
          [ "$install" = "$outputs" ] || {
            echo "meta.outputsToInstall is '$install', expected '$outputs'" >&2
            exit 1
          }

          [ -L "${packages.mano.man}/share/man/man1/mano-base.1" ] || {
            echo "man output was not symlinked in by linktree" >&2
            exit 1
          }

          [ -e "${manoEnv}/bin/mano" ]
          [ -e "${manoEnv}/share/man/man1/mano-base.1" ]
          "${packages.mano}/bin/mano" | grep -qx 'mano --wrapped'
        '';

        # the base swapped from outside the package definition: arg0, the
        # linked-in outputs and passthru.unwrapped all follow it
        override = check "override" ''
          "${swapped}/bin/mano" | grep -qx 'swapped --wrapped'

          [ -L "${swapped}/bin/mano-swapped" ] || {
            echo "the new base's out was not linked in" >&2
            exit 1
          }
          [ ! -e "${swapped}/bin/mano-base" ] || {
            echo "the original base is still linked in" >&2
            exit 1
          }
          [ -L "${swapped.man}/share/man/man1/mano-swapped.1" ] || {
            echo "the new base's man was not linked in" >&2
            exit 1
          }

          [ "${swapped.passthru.unwrapped}" = "${swappedBase}" ] || {
            echo "passthru.unwrapped still points at the original base" >&2
            exit 1
          }

          "${packages.mano}/bin/mano" | grep -qx 'mano --wrapped'
        '';
      };
    };
}
