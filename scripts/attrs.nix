# legacyPackages -> {<attr> = {drv, update, cache, python};}, nested sets flattened to "set.name"
packages: let
  info = p: {
    drv = p.drvPath;
    update = !(p ? noUpdate);
    # the binary cache is public
    cache = !(p.meta.unfree or false || p ? noCache);
    # only nixpkgs' Python builders make a dist output
    python = builtins.elem "dist" (p.outputs or []);
  };
  flatten = prefix: set:
    builtins.concatLists (map (name: let
      p = set.${name};
    in
      if p.type or "" == "derivation"
      then [
        {
          name = prefix + name;
          value = info p;
        }
      ]
      else flatten "${prefix}${name}." p) (builtins.attrNames set));
in
  builtins.listToAttrs (flatten "" packages)
