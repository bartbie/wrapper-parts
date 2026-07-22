{ inputs, lib, ... }:
let
  # Same tree the test packages use, so the docs cannot describe a stale API.
  wrapper-parts = (import ./../..).modules.dream2nix.default;
in
{
  perSystem =
    { pkgs, config, ... }:
    let
      # raw, to reach `options`; the derivation is not wanted here.
      eval = inputs.dream2nix.lib.evalModules {
        packageSets.nixpkgs = pkgs;
        raw = true;
        modules = lib.flatten wrapper-parts;
      };

      optionsDoc = pkgs.nixosOptionsDoc {
        # Only this project's options; dream2nix core would drown them.
        options = { inherit (eval.options) wrapper; };
        # Bare paths render as links into nixpkgs on GitHub, which these are
        # not. Two files declare everything; the pointer is not worth a lie.
        transformOptions = opt: opt // { declarations = [ ]; };
        warningsAreErrors = false;
      };

      style = pkgs.writeText "style.css" ''
        body {
          max-width: 50rem;
          margin: 2rem auto;
          padding: 0 1rem;
          font-family: system-ui, sans-serif;
          line-height: 1.5;
          /* Explicit, so the sticky search box inherits something opaque. */
          background: #fff;
          color: #111;
        }
        code { background: #0001; padding: 0 0.2em; border-radius: 3px; }
        pre { background: #0001; padding: 0.6em; overflow-x: auto; }
        blockquote {
          margin: 0.6em 0;
          padding-left: 0.8em;
          border-left: 3px solid #0003;
        }
        #search {
          position: sticky;
          top: 0;
          display: flex;
          gap: 0.5rem;
          align-items: baseline;
          padding: 0.6rem 0;
          background: inherit;
        }
        #q {
          flex: 1;
          padding: 0.4em 0.6em;
          font: inherit;
          color: inherit;
          background: #0001;
          border: 1px solid #0003;
          border-radius: 4px;
        }
        #count { font-size: 0.85em; opacity: 0.7; }
        #empty { display: none; opacity: 0.7; }
        body.no-hits #empty { display: block; }
        @media (prefers-color-scheme: dark) {
          body { background: #16181c; color: #e6e6e6; }
          code, pre, #q { background: #fff1; }
          #q { border-color: #fff3; }
          a { color: #7cb7ff; }
        }
      '';

      searchBox = pkgs.writeText "search.html" ''
        <div id="search">
          <input id="q" type="search" placeholder="filter options (/)" autofocus>
          <span id="count"></span>
        </div>
        <p id="empty">No option matches.</p>
      '';

      # Matches names and descriptions alike - the option you want is often the
      # one whose text mentions the thing, not the one named after it.
      searchScript = pkgs.writeText "search.js.html" ''
        <script>
          const q = document.getElementById("q");
          const count = document.getElementById("count");
          const toc = document.getElementById("TOC");
          const secs = [...document.querySelectorAll("section.level2")].map((s) => ({
            el: s,
            item: toc && toc.querySelector('a[href="#' + s.id + '"]'),
            text: s.textContent.toLowerCase(),
          }));

          function apply() {
            const needle = q.value.trim().toLowerCase();
            let hits = 0;
            for (const s of secs) {
              const hit = !needle || s.text.includes(needle);
              s.el.hidden = !hit;
              if (s.item) s.item.parentElement.hidden = !hit;
              if (hit) hits++;
            }
            count.textContent = needle ? hits + "/" + secs.length : "";
            document.body.classList.toggle("no-hits", hits === 0);
            if (toc) toc.hidden = !!needle;
          }

          q.addEventListener("input", apply);
          q.addEventListener("keydown", (e) => {
            if (e.key === "Escape") {
              q.value = "";
              apply();
            }
          });
          document.addEventListener("keydown", (e) => {
            if (e.key === "/" && document.activeElement !== q) {
              e.preventDefault();
              q.focus();
            }
          });
          apply();
        </script>
      '';
    in
    {
      packages.docs = pkgs.runCommand "wrapper-parts-docs" { nativeBuildInputs = [ pkgs.pandoc ]; } ''
        mkdir -p "$out"
        pandoc --from commonmark_x --to html5 \
          --standalone --embed-resources --toc --toc-depth=2 --section-divs \
          --metadata title="wrapper-parts options" \
          --css ${style} \
          --include-before-body ${searchBox} \
          --include-after-body ${searchScript} \
          ${optionsDoc.optionsCommonMark} -o "$out/index.html"
      '';

      apps.docs = {
        type = "app";
        program = lib.getExe (
          pkgs.writeShellApplication {
            name = "browse-docs";
            runtimeInputs = [ pkgs.xdg-utils ];
            text = ''exec xdg-open "${config.packages.docs}/index.html"'';
          }
        );
      };
    };
}
