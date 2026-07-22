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
        linkOutput =
          let
            src = config.mkDerivation.src;
          in
          output:
          lib.optionalString (builtins.hasAttr output src) ''
            if [ -d "${src.${output}}" ]; then
              echo "Symlinking ${output}"
              linktree "${src.${output}}" "''${${output}}" || {
                echo "Failed to symlink ${output}" >&2
                exit 1
              }
            else
              echo "Warning: ${output} output not found on wrapper.src" >&2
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

        installPhase =
          # sh
          ''
            echo arg0 "${wrapper.arg0}"
            echo execName "${wrapper.exeName}"
            echo base "${wrapper.base}"
            echo src $src
            ${lib.concatMapStringsSep "\n" linkOutput wrapper.outputsToLink}
            ${wrapExe} ${wrapper.arg0} "${wrapperExe}" ${lib.concatStringsSep " " wrapper.makeWrapperArgs}
          '';
      };
  };
}
