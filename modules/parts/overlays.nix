{
  inputs,
  self,
  ...
}: let
  lib = import ./_lib.nix;
in {
  flake-file.inputs = {
    # INFO:
    # url-style declarations — flake-edit (auto-follow) does not match
    # attrset-style (type/owner/repo/ref) inputs as follows targets
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-master.url = "github:NixOS/nixpkgs";
    nixpkgs-packages.url = "github:NixOS/nixpkgs/nixos-unstable";
    jonhermansen-nur-packages.url = "github:jonhermansen/nur-packages";
    chaotic.url = "github:chaotic-cx/nyx";
    nur.url = "github:nix-community/NUR";
    wrappers.url = "github:nix-community/nix-wrapper-modules";
    nix-wrapper-modules.url = "github:nix-community/nix-wrapper-modules";

    angeldust-nix-packages = {
      url = "git+https://tangled.org/did:plc:jv6arfakxixeyppnbxhf6blz";
      # INFO: keep the subtree on nix-packages' own pinned inputs; dev tooling
      # (flake-parts, pkgs-by-name, treefmt-nix, import-tree) is deduplicated
      inputs = lib.mkNativeInputs [] self.inputs.angeldust-nix-packages.inputs;
    };
  };

  flake = _: {
    overlays.default = lib.overlay inputs;
  };
}
