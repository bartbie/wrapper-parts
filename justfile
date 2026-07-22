# list recipes
default:
    @just --list

# enter the dev shell
shell:
    nix-shell

# run every check, in place
test:
    nix-build --no-out-link -E 'builtins.attrValues (import ./test).checks.${builtins.currentSystem}'

# run one check, in place
check name:
    nix-build --no-out-link -E '(import ./test).checks.${builtins.currentSystem}."{{ name }}"'

# run every check through the flake
test-flake:
    cd test && nix flake check

# render the options docs to result-docs/index.html
docs:
    nix-build --out-link result-docs -E '(import ./test).packages.${builtins.currentSystem}.docs'

# render the options docs and open them
docs-open: docs
    xdg-open result-docs/index.html
