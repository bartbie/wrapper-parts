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
      };
    };
}
