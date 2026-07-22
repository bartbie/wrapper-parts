{
  lib,
  config,
  ...
}:
let
  inherit (config) wrapper;
  tools = config.deps.wrapperTools;
in
{
  config = {
    deps =
      { nixpkgs, ... }:
      {
        inherit (nixpkgs) writeShellScriptBin;
        wrapperTools = {
          mkWrapper =
            if wrapper.variant == "binary" then
              nixpkgs.makeBinaryWrapper
            else if wrapper.variant == "shell" then
              nixpkgs.makeShellWrapper
            else
              wrapper.variant;

          linktree = nixpkgs.writeShellScriptBin "linktree" ''
            set -eu
            src=$(readlink -f "$1")
            dst="$2"
            mkdir -p "$dst"
            find "$src" -type d -printf '%P\n' | while IFS= read -r rel; do
              [ -z "$rel" ] && continue
              mkdir -p "$dst/$rel"
            done
            find "$src" -type l -printf '%P\n' | while IFS= read -r rel; do
              target=$(readlink "$src/$rel")
              ln -s "$target" "$dst/$rel"
            done
            find "$src" -type f -printf '%P\n' | while IFS= read -r rel; do
              ln -s "$src/$rel" "$dst/$rel"
            done
          '';
        };
      };

    mkDerivation =
      let
        src = config.mkDerivation.src;

        # Linking into an output the derivation never declared leaves `$man`
        # and friends empty. Only what src actually carries is declarable.
        linkedOutputs = lib.filter (output: builtins.hasAttr output src) wrapper.outputsToLink;

        linkOutput =
          output:
          # A missing output is as often a typo as the ["out" "man"] default
          # meeting a single-output package. Warn, don't fail.
          if !(builtins.hasAttr output src) then
            ''
              echo "Warning: mkDerivation.src has no ${output} output, skipping" >&2
            ''
          else
            ''
              if [ -d "${src.${output}}" ]; then
                echo "Symlinking ${output}"
                linktree "${src.${output}}" "''${${output}}" || {
                  echo "Failed to symlink ${output}" >&2
                  exit 1
                }
              else
                # Declared, so it has to exist; empty beats unfilled.
                mkdir -p "''${${output}}"
                echo "Warning: ${output} output of mkDerivation.src is not a directory, skipping" >&2
              fi
            '';

        wrapExe =
          if wrapper.variant == "binary" then
            "makeBinaryWrapper"
          else if wrapper.variant == "shell" then
            "makeShellWrapper"
          else
            lib.getExe tools.mkWrapper;

        wrapperExe = "${builtins.placeholder "out"}/bin/${wrapper.exeName}";
      in
      {
        dontUnpack = lib.mkDefault true;
        dontConfigure = lib.mkDefault true;
        dontBuild = lib.mkDefault true;

        nativeBuildInputs = [
          tools.mkWrapper
          tools.linktree
        ];

        src = lib.mkDefault wrapper.base;

        outputs = lib.unique ([ "out" ] ++ linkedOutputs);

        installPhase =
          # sh
          ''
            runHook preInstall

            ${lib.concatMapStringsSep "\n" linkOutput wrapper.outputsToLink}

            # INVARIANT: wrapper beats a same-named linktree symlink.
            # makeShellWrapper's `>` would follow it into the store.
            rm -f "${wrapperExe}"
            ${wrapExe} ${wrapper.arg0} "${wrapperExe}" ${lib.concatStringsSep " " wrapper.makeWrapperArgs}

            runHook postInstall
          '';
      };
  };
}
