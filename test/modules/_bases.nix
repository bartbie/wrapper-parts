# Multi-output stand-in for the wrapper tests. nixpkgs has no package with a
# `man` output cheap enough to sit behind every check, and the greeting makes
# which base answered visible from the wrapper.
{
  pkgs,
  name,
  greeting,
}:
pkgs.runCommand "wrapper-parts-base-${name}"
  {
    outputs = [
      "out"
      "man"
    ];
    meta.mainProgram = name;
  }
  ''
    mkdir -p "$out/bin"
    {
      echo '#!${pkgs.runtimeShell}'
      echo 'echo "${greeting} $*"'
    } > "$out/bin/${name}"
    chmod +x "$out/bin/${name}"

    mkdir -p "$man/share/man/man1"
    echo '.TH ${name} 1' > "$man/share/man/man1/${name}.1"
  ''
