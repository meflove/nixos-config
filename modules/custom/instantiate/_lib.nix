inputs: lib: _new: let
  # INFO:
  # Extra `lib` helpers for the host/user module system, applied via
  # `lib.extend (import ./_lib.nix inputs)` in instantiate/nixos.nix.
  # flattenSecrets/… replace the old `extendedLib`; nix-secrets is kept as the
  # secrets backend (see modules/core/nix-secrets).
  # Flat per-secret options of sops-nix (sops.secrets.<name>)
  sopsSecretOptions = [
    "neededForUsers"
    "owner"
    "group"
    "mode"
    "path"
    "sopsFile"
    "format"
    "key"
    "restartUnits"
    "reloadUnits"
  ];

  # Flat per-secret options of nix-secrets (security.nix-secrets.secrets.<name>)
  nixSecretsOptions = [
    "name"
    "generator"
    "placeholder"
    "recipients"
  ];

  secretLeafOptions = sopsSecretOptions ++ nixSecretsOptions;

  isSecretConfig = attrs:
    lib.all (name: builtins.elem name secretLeafOptions) (lib.attrNames attrs);

  flattenAttrsBy = isLeaf: separator: root: let
    joinPath = lib.concatStringsSep separator;

    flattenPath = path: group:
      if lib.isAttrs group && lib.length (lib.attrNames group) > 0 && !isLeaf group
      then
        lib.foldlAttrs (
          result: groupName: nestedGroup:
            result // flattenPath (path ++ [groupName]) nestedGroup
        ) {}
        group
      else {"${joinPath path}" = group;};
  in
    flattenPath [] root;

  flattenSecrets = flattenAttrsBy isSecretConfig "/";

  flattenAttrsWithSep = flattenAttrsBy (_: false);

  flattenAttrsDot = flattenAttrsWithSep ".";
in {
  inherit
    flattenSecrets
    flattenAttrsWithSep
    flattenAttrsDot
    ;

  stylix = {
    mkTarget = import "${inputs.stylix}/stylix/mk-target.nix";

    mkImage = pkgs: image: colors:
      pkgs.runCommand "stylix-image.png" {} (
        lib.concatStringsSep " " [
          (lib.getExe pkgs.lutgen)
          "apply"
          image
          "-o"
          "$out"
          "--"
          (builtins.concatStringsSep " " colors)
        ]
      );
  };
}
