{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager-unstable = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    llm-agents = {
      url = "github:numtide/llm-agents.nix";
    };
    rustfs = {
      url = "github:rustfs/rustfs-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hex = {
      url = "github:anomalyco/hex";
    };
    hokum = {
      url = "github:anomalyco/hokum";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-unstable,
      disko,
      home-manager,
      home-manager-unstable,
      agenix,
      rustfs,
      llm-agents,
      hex,
      hokum,
      ...
    }:
    let
      system = "x86_64-linux";
      overlay-unstable = final: prev: {
        unstable = import nixpkgs-unstable {
          system = prev.stdenv.hostPlatform.system;
          config.allowUnfree = true;
          config.permittedInsecurePackages = [
            "pinchflat-2025.9.26"
          ];
        };
      };

      commonModules = [
        (
          { config, pkgs, ... }:
          {
            nixpkgs.overlays = [ overlay-unstable ];
            services.rustfs.package = rustfs.packages.${system}.default;
          }
        )
        home-manager.nixosModules.home-manager
        rustfs.nixosModules.rustfs
      ];

      homeManagerConfig = user: {
        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;
        home-manager.extraSpecialArgs = {
          llmAgents = llm-agents.packages.${system};
          hexPackage = hex.packages.${system}.hex;
          hokumPackage = hokum.packages.${system}.default;
        };
        home-manager.users.${user} = import ./home/${user}.nix;
        home-manager.sharedModules = [
          agenix.homeManagerModules.default
          hex.homeManagerModules.hex
        ];
      };

      agenixConfig = secrets: [
        agenix.nixosModules.default
        {
          environment.systemPackages = [ agenix.packages.${system}.default ];
          age.secrets = secrets;
        }
      ];

      hostConfig = import ./lib/hosts.nix;

      mkSystem =
        {
          hostname,
          homeUser,
          extraModules ? [ ],
          agenixSecrets ? { },
        }:
        nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit hostname homeUser hostConfig; };
          modules =
            commonModules
            ++ [
              ./hosts/common.nix
              ./hosts/${hostname}
              ./users/${homeUser}.nix
              (homeManagerConfig homeUser)
              {
                disabledModules = [ "services/misc/duckdns.nix" ];
              }
            ]
            ++ extraModules
            ++ agenixConfig (
              {
                home-assistant-token = {
                  file = ./secrets/home-assistant-token.age;
                  owner = homeUser;
                };
              }
              // agenixSecrets
            );
        };

      forAllSystems = nixpkgs.lib.genAttrs [
        "x86_64-linux"
        "aarch64-linux"
      ];
    in
    {
      devShells = forAllSystems (
        sys:
        let
          pkgs = import nixpkgs {
            system = sys;
            config.allowUnfree = true;
          };
          unstablePkgs = import nixpkgs-unstable {
            system = sys;
            config.allowUnfree = true;
          };
        in
        {
          default = pkgs.mkShell {
            packages = [
              pkgs.nixd
              pkgs.nixfmt-tree
              unstablePkgs.prek
              pkgs.nodejs
              pkgs.python3
              pkgs.uv
            ];
          };
        }
      );

      nixosConfigurations = {
        "naruto" = mkSystem {
          hostname = "naruto";
          homeUser = "manager";
          agenixSecrets = {
            user-manager-password = {
              file = ./secrets/user-manager-password.age;
            };
            pocket-id = {
              file = ./secrets/pocket-id.age;
            };
            karakeep = {
              file = ./secrets/karakeep.age;
              owner = "karakeep";
              group = "karakeep";
            };
            gatus-push-token = {
              file = ./secrets/gatus-push-token.age;
            };
            home-assistant = {
              file = ./secrets/home-assistant.age;
              owner = "hass";
              group = "hass";
              path = "/var/lib/hass/secrets.yaml";
            };
          };
          extraModules = [
            disko.nixosModules.disko
          ];
        };

        "luffy" = mkSystem {
          hostname = "luffy";
          homeUser = "manager";
          agenixSecrets = {
            duckdns-token = {
              file = ./secrets/duckdns-token.age;
              mode = "640";
              owner = "traefik";
              group = "traefik";
            };
            user-manager-password = {
              file = ./secrets/user-manager-password.age;
            };
            gatus-push-token = {
              file = ./secrets/gatus-push-token.age;
            };
          };
        };

        "eren" = mkSystem {
          hostname = "eren";
          homeUser = "manager";
          agenixSecrets = {
            user-manager-password = {
              file = ./secrets/user-manager-password.age;
            };
            rustfs-access-key = {
              file = ./secrets/rustfs-access-key.age;
              owner = "rustfs";
              group = "rustfs";
            };
            rustfs-secret-key = {
              file = ./secrets/rustfs-secret-key.age;
              owner = "rustfs";
              group = "rustfs";
            };
          };
          extraModules = [
            disko.nixosModules.disko
          ];
        };

        "yoda" = mkSystem {
          hostname = "yoda";
          homeUser = "claes";
          agenixSecrets = {
            user-claes-password = {
              file = ./secrets/user-claes-password.age;
            };
          };
        };

        "ichigo" = mkSystem {
          hostname = "ichigo";
          homeUser = "claes";
          agenixSecrets = {
            user-claes-password = {
              file = ./secrets/user-claes-password.age;
            };
          };
        };
      };
    };
}
