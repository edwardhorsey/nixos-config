{
  description = "NixOS configurations for home infrastructure";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    nixpkgs2611.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgsUnstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    agenix.url = "github:ryantm/agenix";
    secrets = {
      url = "git+ssh://git@git.watta.gdn:222/ned/nixos-secrets.git";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs2611,
      agenix,
      secrets,
      ...
    }@inputs:
    let
      forAllSystems = nixpkgs.lib.genAttrs nixpkgs.lib.platforms.linux;
      secretsArgs = {
        secrets = secrets.outPath;
      };
    in
    {
      formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixfmt);

      nixosConfigurations.adriana = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = secretsArgs;
        modules = [
          ./machines/adriana/adriana.nix
          agenix.nixosModules.default
        ];
      };

      nixosConfigurations.dasha = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = secretsArgs;
        modules = [
          ./machines/dasha/dasha.nix
          agenix.nixosModules.default
        ];
      };

      nixosConfigurations.oscar = nixpkgs2611.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = secretsArgs;
        modules = [
          ./machines/oscar/oscar.nix
          agenix.nixosModules.default
        ];
      };

      nixosConfigurations.t14 = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          ./machines/t14/t14.nix
        ];
      };
    };
}
