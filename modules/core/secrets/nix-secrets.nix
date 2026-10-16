_: {
  flake-file.inputs = {
    nix-secrets.url = "github:unnamed-systems/nix-secrets/8ebc3579d40a82fa2f13ed0bdca7e6ecbcc55f92";
  };
  angl.core.secrets.nix-secrets = {
    nixos = {
      host,
      user,
      ...
    }: {
      security.nix-secrets = {
        enable = true;

        storagePath = "${host.flakeDir}/nix-secrets";
        storage = ../../../nix-secrets;
        identityPaths = [
          "/var/lib/nix-secrets/key.txt"
          "/etc/ssh/ssh_host_ed25519_key"
          "/home/${user.userName}/.config/nix-secrets/age/keys.txt"
          "/home/${user.userName}/.ssh/id_ed25519"
        ];

        recipientAliases = {
          angeldust = "age1hwfdncsemngkf4ekvpfegpgyt6z9ktc6pkxcsaq79shr72n4gg0sxeyrpa";
          nixos-pc = "age1v9ywaj5zwsxncha5ylh8semx33qhq0ygr4ur7k39q70nd7medd9qp2e6l9";
        };
        defaultRecipients = [
          "nixos-pc"
          "angeldust"
        ];
      };
    };
  };
}
