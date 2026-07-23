# wrapper-parts

dream2nix modules for building wrapper derivations: take a package, put a
wrapper in front of its main program, keep the rest of its outputs.

The wrapper is a real derivation, so it carries the base package's `meta` and
`passthru` (with `passthru.unwrapped` pointing back at the original) and
symlinks the base's outputs into its own via linktree.

## Use

No inputs of its own; import the tree and hand it to dream2nix.

```nix
# flake
inputs.wrapper-parts.url = "github:bartbie/wrapper-parts";

# or plain nix
let wrapper-parts = import (fetchTarball "..."); in ...
```

Both expose the same attribute:

```nix
dream2nix.lib.importPackages {
  # ...
  modules = [ wrapper-parts.modules.dream2nix.default ];
}
```

Then, per package:

```nix
{ config, ... }:
{
  name = "hola";
  version = "2.12";

  deps = { nixpkgs, ... }: { base = nixpkgs.hello; };

  wrapper = {
    args.prepend = [ "--greeting" "hola" ];
    env.vars.EDITOR.value = "nvim";
  };
}
```

`deps.base` becomes `wrapper.base` by default. Everything else follows from it:
`arg0` is the base's main program, `mkDerivation.src` is the base itself, and
`exeName` is `config.name`.

## Options

All under `wrapper.`:

| Option | Default | |
|---|---|---|
| `base` | `deps.base` | package being wrapped |
| `exeName` | `config.name` | wrapper binary name under `$out/bin` |
| `arg0` | `lib.getExe base` | executable the wrapper runs |
| `outputsToLink` | `[ "out" "man" ]` | outputs of `mkDerivation.src` to symlink in; `[ ]` to skip |
| `args.prepend` / `args.append` | `[ ]` | flags before / after the user's own |
| `env.vars.<name>` | `{ }` | `action` of `set`, `set-default`, `unset`, `prefix`, `suffix`; plus `value` and `separator` |
| `env.prependPath` | `[ ]` | store paths in front of `PATH`; compiles to a `prefix` on `PATH` |
| `preScript` | `""` | shell fragment run before the executable; `shell` variant only |
| `variant` | `"binary"` | `binary`, `shell`, or a store path used as the wrapper maker |
| `makeWrapperArgs` | derived | escape hatch, passed through unescaped |

An entry in `outputsToLink` that the src lacks is skipped with a warning, not an
error - the default names `man`, which single-output packages will not have.
Whatever is left drives the wrapper's own `outputs` and `meta.outputsToInstall`.

## Extra modules

Beside the default set, imported per package that wants them:

```nix
modules = [
  wrapper-parts.modules.dream2nix.default
  wrapper-parts.modules.dream2nix.base-passthru
];
```

`base-passthru` serves the base's `passthru` attributes from the wrapper itself.
Off by default, since `passthru.unwrapped` already reaches them.

## Tests and docs

Both live in a separate flake so the module tree stays dependency-free.

```
just test         # every check, evaluated in place
just check NAME   # one check
just test-flake   # the same checks through the flake
just docs-open    # render the options to HTML and open them
just shell        # dev shell
```

The in-place recipes are `nix-build` on `./test`; the flake path first copies
the tree into the store, which is most of its runtime. Both build the same
derivations.

## License

MIT. See [LICENSE](LICENSE).

The `wrapper.env` API and parts of its option documentation come from
[wrapper-manager-fds](https://github.com/foo-dogsquared/nix-module-wrapper-manager-fds)
by foo-dogsquared, also MIT.
