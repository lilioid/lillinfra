{
  description = "lillinfra - lillys infrastructure configuration";

  inputs = {
    # nixpkgs
    nixpkgs.url = "https://channels.nixos.org/nixos-26.11/nixexprs.tar.zst";
    nixpkgs-unstable.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";

    # some helpers for writing flakes with less repetition
    systems.url = "github:nix-systems/default-linux";

    # dotfile (and user package) manager
    home-manager = {
      url = "github:nix-community/home-manager?ref=release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # disk partitioning description
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # secret management
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # # more output formats for nixos images
    # nixos-generators = {
    #   url = "github:nix-community/nixos-generators";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };

    # treeformat for specifying how to properly format files in this repo
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # lanzaboot for secure-boot on nixos
    # https://github.com/nix-community/lanzaboote
    lanzaboote = {
      url = "github:nix-community/lanzaboote?ref=v1.1.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # cookied (not yet merged in nixpkgs)
    cookied = {
      url = "git+https://codeberg.org/lilly/cookied.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # niri flake to configure niri natively via nixos options
    niri = {
      url = "github:bugeats/niri-flake";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
      inputs.nixpkgs-stable.follows = "nixpkgs";
    };

    sable-next = {
      url = "git+https://git.sable.moe/SableClient/sable-next.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      systems,
      treefmt-nix,
      cookied,
      sable-next,
      ...
    }:
    let
      # define a lix overlay to use Lix everywhere
      # https://lix.systems/add-to-config/
      lixOverlay = (
        final: prev: {
          inherit (final.lixPackageSets.latest)
            lix
            nixpkgs-review
            nix-update
            nix-eval-jobs
            nix-fast-build
            nix-serve-ng
            ;
        }
      );

      sableOverlay = (final: prev: {
        inherit (sable-next.outputs.packages."${prev.stdenv.hostPlatform.system}")
          sable
          sable-unwrapped
          sable-desktop
          sable-wasm-bindgen-cli;
      });

      # instantiate nixpkgs for the given system, configuring this flake's overlay too
      mkPkgs =
        nixpkgs: system:
        import nixpkgs {
          localSystem = nixpkgs.lib.systems.systemToAttrs system;
          overlays = [
            lixOverlay
            sableOverlay
            self.overlays.default
            cookied.overlays.default
          ];
          config = {
            allowUnfree = true;
            nvidia.acceptLicense = true;
          };
        };
      # helper to iterate over all supported systems, passing the corresponding nixpkgs set
      eachSystem = f: nixpkgs.lib.genAttrs (import systems) (system: f (mkPkgs nixpkgs system));
      # evaluate the treefmt.nix module given an instantiated nixpkgs
      treefmtEval = pkgs: treefmt-nix.lib.evalModule pkgs ./treefmt.nix;
    in
    {
      nixosConfigurations = import ./nix/systems {
        flake = self;
        mkPkgs = mkPkgs;
      };
      overlays.default =
        final: prev:
        import ./nix/packages {
          flake = self;
          pkgs = prev;
        };
      packages = eachSystem (
        pkgs:
        import ./nix/packages {
          inherit pkgs;
          flake = self;
        }
      );

      devShells = eachSystem (pkgs: {
        default = pkgs.mkShell {
          packages = with pkgs; [
            fluxcd
            kubectl
            kustomize
            kubernetes-helm
            jq
            cmctl
            age
            ssh-to-age
            woodpecker-cli
            python3
            python3Packages.ipython
            pre-commit
            show-nixos-diff
            kustomize-sops
            opentofu
          ];
        };
      });

      # maintenance
      formatter = eachSystem (pkgs: (treefmtEval pkgs).config.build.wrapper);
      checks = eachSystem (pkgs: {
        formatting = (treefmtEval pkgs).config.build.check self;
      });
    };
}
