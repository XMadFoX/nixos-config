{
  description = "Nixos config flake";

  nixConfig = {
    extra-substituters = [
      "https://cache.numtide.com"
      "https://noctalia.cachix.org"
      "https://vicinae.cachix.org"
    ];
    extra-trusted-public-keys = [
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
      "vicinae.cachix.org-1:1kDrfienkGHPYbkpNj1mWTr7Fm1+zcenzgTizIcI3oc="
    ];
  };

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    master.url = "github:nixos/nixpkgs/master";
    chaotic.url = "github:chaotic-cx/nyx/nyxpkgs-unstable";
    catppuccin.url = "github:catppuccin/nix";
    pi = {
      url = "github:earendil-works/pi/stable";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hyprland.url = "github:hyprwm/Hyprland";
    hyprland-plugins = {
      url = "github:hyprwm/hyprland-plugins";
      inputs.hyprland.follows = "hyprland";
    };
    nix-gaming.url = "github:fufexan/nix-gaming";
    nur.url = "github:nix-community/NUR";
    lix = {
      url = "git+https://git@git.lix.systems/lix-project/lix?ref=refs/tags/2.90-beta.1";
      flake = false;
    };
    lix-module = {
      url = "git+https://git.lix.systems/lix-project/nixos-module";
      inputs.lix.follows = "lix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      # IMPORTANT: we're using "libgbm" and is only available in unstable so ensure
      # to have it up-to-date or simply don't specify the nixpkgs input
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Linux-only system list. Several inputs default to nix-systems/default
    # (which includes x86_64-darwin); nixpkgs 26.11 dropped x86_64-darwin, so
    # any flake-parts/treefmt transposition over that list fails to evaluate.
    systems.url = "github:nix-systems/default-linux/31732fcf5e8fea42e59c2488ad31a0e651500f68";

    helium = {
      url = "github:schembriaiden/helium-browser-nix-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.utils.inputs.systems.follows = "systems";
    };
    mango.url = "github:DreamMaoMao/mango";
    dms = {
      url = "github:AvengeMedia/DankMaterialShell/stable";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    noctalia = {
      url = "github:noctalia-dev/noctalia";
    };
    luciole = {
      url = "github:noctalia-dev/luciole";
    };
    umbriel = {
      # Umbriel vendors SceneFX as a submodule, so use the git fetcher.
      url = "git+https://github.com/noctalia-dev/umbriel?submodules=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    vicinae = {
      url = "github:vicinaehq/vicinae";
      inputs.systems.follows = "systems";
    };
    vicinae-extensions = {
      url = "github:vicinaehq/extensions";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.vicinae.follows = "vicinae";
      inputs.systems.follows = "systems";
    };
    nsticky = {
      url = "github:lonerOrz/nsticky";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    handy = {
      url = "github:cjpais/handy";
      inputs.nixpkgs.follows = "nixpkgs";
      # bun2nix is flake-parts based and would evaluate treefmt for darwin
      inputs.bun2nix.inputs.systems.follows = "systems";
    };
    llm-agents = {
      url = "github:numtide/llm-agents.nix";
      inputs.systems.follows = "systems";
    };

    # Personal Neovim config built with nvf, living in ~/nix/nvf.
    # git+file: only sees *committed* content, so commit there and run
    # `nix flake update mynvim` here before rebuilding.
    mynvim = {
      url = "git+file:///home/madfox/nix/nvf";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Settings/KDL module only. Compositor comes from nixpkgs (26.04, Hydra).
    niri.url = "github:sodiboo/niri-flake/very-refactor";
  };

  outputs =
    {
      self,
      nixpkgs,
      chaotic,
      master,
      catppuccin,
      home-manager,
      lix-module,
      nur,
      nix-gaming,
      mango,
      ...
    }@inputs:
    {
      packages = nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ] (
        system:
        let
          pkgs = import nixpkgs {
            inherit system;
            config.allowUnfree = true;
            overlays = [
              (import ./overlays/llama-cpp-turboquant.nix)
              (import ./overlays/zed-editor.nix)
              inputs.pi.overlays.default
            ];
          };
        in
        {
          pi-coding-agent = pkgs.pi;
          llama-cpp-turboquant = pkgs.llama-cpp-turboquant;
          llama-cpp-turboquant-cuda = pkgs.llama-cpp-turboquant-cuda;
          nsticky = inputs.nsticky.packages.${system}.nsticky;
        }
      );

      nixosConfigurations.tsiteli = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; };
        modules = [
          nur.modules.nixos.default
          chaotic.nixosModules.default
          catppuccin.nixosModules.catppuccin
          {
            nixpkgs.overlays = [
              (import ./overlays/llama-cpp-turboquant.nix)
              (import ./overlays/zed-editor.nix)
              inputs.pi.overlays.default
              (import ./overlays/openldap.nix)
              inputs.llm-agents.overlays.shared-nixpkgs
              # (import ./overlays/ollama.nix)
            ];
          }

          inputs.niri.nixosModules.niri
          inputs.umbriel.nixosModules.default
          inputs.handy.nixosModules.default

          ./hosts/laptop/configuration.nix
          home-manager.nixosModules.home-manager
          mango.nixosModules.mango
          (
            { pkgs, ... }:
            {
              nix.settings = {
                substituters = [
                  "https://cache.numtide.com"
                  "https://niri.cachix.org"
                  "https://vicinae.cachix.org"
                ];
                trusted-public-keys = [
                  "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
                  "niri.cachix.org-1:Wv0OmO7PsuocRKzfDoJ3mulSl7Z6oezYhGhR+3W2964="
                  "vicinae.cachix.org-1:1kDrfienkGHPYbkpNj1mWTr7Fm1+zcenzgTizIcI3oc="
                ];
              };
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.extraSpecialArgs = { inherit inputs; };
              home-manager.users.madfox = {
                imports = [
                  inputs.vicinae.homeManagerModules.default
                  inputs.handy.homeManagerModules.default
                  inputs.nsticky.homeModules.default
                  ./userfiles/madfox.nix
                  catppuccin.homeModules.catppuccin
                  mango.hmModules.mango
                  inputs.dms.homeModules.dank-material-shell
                  inputs.noctalia.homeModules.default
                  inputs.luciole.homeModules.default
                ];
              };
              home-manager.backupFileExtension = "backup";

              programs.umbriel.enable = true;
              # programs.handy.enable = true; # temp: handy fails to link (-lsqlite3) on current nixpkgs
              users.users.madfox.extraGroups = [ "input" ];

              # Optionally, use home-manager.extraSpecialArgs to pass arguments to home.nix
            }
          )
        ];
      };
      nixosConfigurations.gvino = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; };
        modules = [
          nur.modules.nixos.default
          chaotic.nixosModules.default
          catppuccin.nixosModules.catppuccin
          {
            nixpkgs.overlays = [
              (import ./overlays/llama-cpp-turboquant.nix)
              (import ./overlays/zed-editor.nix)
              inputs.pi.overlays.default
              (import ./overlays/openldap.nix)
              inputs.llm-agents.overlays.shared-nixpkgs
            ];
          }

          inputs.niri.nixosModules.niri
          inputs.umbriel.nixosModules.default
          inputs.handy.nixosModules.default

          ./hosts/gvino/configuration.nix
          home-manager.nixosModules.home-manager
          (
            {
              config,
              lib,
              pkgs,
              ...
            }:
            {
              # takes care of setting up portals & other system services
              programs.niri.enable = true;
              programs.niri.package = pkgs.niri;
              programs.umbriel.enable = true;

              programs.uwsm = {
                enable = true;
                waylandCompositors.niri = {
                  prettyName = "niri";
                  comment = "niri compositor managed by UWSM";
                  binPath = "/run/current-system/sw/bin/niri";
                };
              };
            }
          )
          mango.nixosModules.mango
          (
            { pkgs, ... }:
            {
              nix.settings = {
                substituters = [
                  "https://cache.numtide.com"
                  "https://niri.cachix.org"
                  "https://vicinae.cachix.org"
                ];
                trusted-public-keys = [
                  "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
                  "niri.cachix.org-1:Wv0OmO7PsuocRKzfDoJ3mulSl7Z6oezYhGhR+3W2964="
                  "vicinae.cachix.org-1:1kDrfienkGHPYbkpNj1mWTr7Fm1+zcenzgTizIcI3oc="
                ];
              };
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.extraSpecialArgs = { inherit inputs; };
              home-manager.users.madfox = {
                imports = [
                  inputs.vicinae.homeManagerModules.default
                  inputs.handy.homeManagerModules.default
                  inputs.nsticky.homeModules.default
                  ./userfiles/madfox.nix
                  catppuccin.homeModules.catppuccin
                  mango.hmModules.mango
                  inputs.dms.homeModules.dank-material-shell
                  inputs.noctalia.homeModules.default
                  inputs.luciole.homeModules.default
                ];
              };
              home-manager.backupFileExtension = "backup";

              # programs.handy.enable = true; # temp: handy fails to link (-lsqlite3) on current nixpkgs
              users.users.madfox.extraGroups = [ "input" ];
            }
          )
        ];
      };
      nixosConfigurations.saperavi = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; };
        modules = [
          nur.modules.nixos.default
          chaotic.nixosModules.default
          catppuccin.nixosModules.catppuccin
          {
            nixpkgs.overlays = [
              (import ./overlays/zed-editor.nix)
              inputs.pi.overlays.default
              inputs.llm-agents.overlays.shared-nixpkgs
            ];
          }

          inputs.niri.nixosModules.niri
          inputs.umbriel.nixosModules.default
          inputs.handy.nixosModules.default

          ./hosts/saperavi/configuration.nix
          home-manager.nixosModules.home-manager
          (
            { pkgs, ... }:
            {
              programs.niri.enable = true;
              programs.niri.package = pkgs.niri;
              programs.umbriel.enable = true;

              programs.uwsm = {
                enable = true;
                waylandCompositors.niri = {
                  prettyName = "niri";
                  comment = "niri compositor managed by UWSM";
                  binPath = "/run/current-system/sw/bin/niri";
                };
              };
            }
          )
          mango.nixosModules.mango
          (
            { pkgs, ... }:
            {
              nix.settings = {
                substituters = [
                  "https://cache.numtide.com"
                  "https://niri.cachix.org"
                  "https://vicinae.cachix.org"
                ];
                trusted-public-keys = [
                  "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
                  "niri.cachix.org-1:Wv0OmO7PsuocRKzfDoJ3mulSl7Z6oezYhGhR+3W2964="
                  "vicinae.cachix.org-1:1kDrfienkGHPYbkpNj1mWTr7Fm1+zcenzgTizIcI3oc="
                ];
              };
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.extraSpecialArgs = { inherit inputs; };
              home-manager.users.madfox = {
                imports = [
                  inputs.vicinae.homeManagerModules.default
                  inputs.handy.homeManagerModules.default
                  inputs.nsticky.homeModules.default
                  ./userfiles/madfox.nix
                  catppuccin.homeModules.catppuccin
                  mango.hmModules.mango
                  inputs.dms.homeModules.dank-material-shell
                  inputs.noctalia.homeModules.default
                  inputs.luciole.homeModules.default
                ];
              };
              home-manager.backupFileExtension = "backup";

              # programs.handy.enable = true; # temp: handy fails to link (-lsqlite3) on current nixpkgs
            }
          )
        ];
      };
      # Reference only: aarch64 port of gvino, tested on a Hetzner CAX31.
      nixosConfigurations.arm-example = self.nixosConfigurations.gvino.extendModules {
        modules = [
          inputs.disko.nixosModules.disko
          ./hosts/arm-example/configuration.nix
        ];
      };

      nixosConfigurations.arm-example-bootstrap = nixpkgs.lib.nixosSystem {
        modules = [
          inputs.disko.nixosModules.disko
          ./hosts/arm-example/bootstrap.nix
        ];
      };
    };
}
