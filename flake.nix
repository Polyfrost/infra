{
    description = "Polyfrost Infrastructure";

    inputs = {
        # Nixpkgs
        nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
        nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-26.05";
        # Nixpkgs forks (usually unmerged PRs)
        nixpkgs-ipv6-lib.url = "github:woojiq/nixpkgs/lib-network-ipv6-first-and-last-addresses";
        # Flake utils
        flake-utils.url = "github:numtide/flake-utils";
        # Treefmt
        treefmt-nix = {
            url = "github:numtide/treefmt-nix";
            inputs.nixpkgs.follows = "nixpkgs";
        };
        # Facter (for hardware configuration)
        nixos-facter = {
            url = "github:nix-community/nixos-facter";
            inputs.nixpkgs.follows = "nixpkgs";
        };
        nixos-facter-modules.url = "github:nix-community/nixos-facter-modules";
        # Nix index (for https://github.com/nix-community/comma)
        nix-index-database = {
            url = "github:nix-community/nix-index-database";
            inputs.nixpkgs.follows = "nixpkgs";
        };
        # Colmena
        colmena.url = "github:zhaofengli/colmena/stable";
        # Sops-nix
        sops-nix = {
            url = "github:Mic92/sops-nix";
            inputs.nixpkgs.follows = "nixpkgs";
        };
        # Disko
        disko = {
            url = "github:nix-community/disko";
            inputs.nixpkgs.follows = "nixpkgs";
        };
        # Nixos-anywhere & nixos-images for deployment
        nixos-anywhere = {
            url = "github:nix-community/nixos-anywhere";
            inputs = {
                nixpkgs.follows = "nixpkgs";
                nixos-stable.follows = "nixpkgs-stable";
                disko.follows = "disko";
            };
        };
        nixos-images = {
            url = "github:nix-community/nixos-images";
            # Nixpkgs inputs deliberately not ignored to avoid rebuilds and use the cache instead
        };
        # Services run on our infra
        backend = {
            url = "github:Polyfrost/backend/v1";
            inputs = {
                nixpkgs.follows = "nixpkgs";
                flake-utils.follows = "flake-utils";
            };
        };
        plus.url = "github:Polyfrost/plus-backend/v1.31.1";
        plus-staging.url = "github:Polyfrost/plus-backend?ref=feat/phone-messages";
        ursa-minor = {
            # url = "github:NotEnoughUpdates/ursa-minor";
            url = "github:Polyfrost/ursa-minor"; # Fork w/ prometheus metrics support
            inputs = {
                flake-utils.follows = "flake-utils";
            };
        };
        website = {
            url = "github:Polyfrost/website/release";
            inputs = {
                nixpkgs.follows = "nixpkgs";
                flake-utils.follows = "flake-utils";
            };
        };
        website-redesign = {
            url = "github:Polyfrost/website?ref=website/redesign";
            inputs = {
                nixpkgs.follows = "nixpkgs";
                flake-utils.follows = "flake-utils";
            };
        };
        plus-website = {
            url = "github:Polyfrost/plus-website/v1.3.3";
            inputs = {
                nixpkgs.follows = "nixpkgs";
                flake-utils.follows = "flake-utils";
            };
        };
        plus-website-staging = {
            url = "github:Polyfrost/plus-website";
            inputs = {
                nixpkgs.follows = "nixpkgs";
                flake-utils.follows = "flake-utils";
            };
        };
        plus-admin-dashboard.url = "github:Polyfrost/plus-admin-dashboard/v2.10.1";
        plus-admin-dashboard-staging.url = "github:Polyfrost/plus-admin-dashboard";
        polyhelper = {
            url = "github:Polyfrost/PolyHelperV2";
            inputs = {
                nixpkgs.follows = "nixpkgs";
                flake-utils.follows = "flake-utils";
            };
        };
        support-agent = {
            url = "github:Polyfrost/support-agent/v0.8.0";
            inputs = {
                nixpkgs.follows = "nixpkgs";
                flake-utils.follows = "flake-utils";
            };
        };
        support-agent-staging = {
            url = "github:Polyfrost/support-agent";
            inputs = {
                nixpkgs.follows = "nixpkgs";
                flake-utils.follows = "flake-utils";
            };
        };
        modmail = {
            url = "github:Polyfrost/modmail/v0.3.1";
            inputs = {
                nixpkgs.follows = "nixpkgs";
                flake-utils.follows = "flake-utils";
            };
        };
        modmail-staging = {
            url = "github:Polyfrost/modmail";
            inputs = {
                nixpkgs.follows = "nixpkgs";
                flake-utils.follows = "flake-utils";
            };
        };
    };

    outputs =
        inputs@{
            self,
            nixpkgs,
            colmena,
            flake-utils,
            nixos-anywhere,
            treefmt-nix,
            ...
        }:
        let
            mkPkgs = system: import nixpkgs { inherit system; };
            pkgsLinux = mkPkgs "x86_64-linux";
            inherit (nixpkgs) lib;
            utils = import ./utils {
                inherit nixpkgs;
                inherit lib;
            };
        in
        {
            hydraJobs = {
                vps = self.nixosConfigurations.vps.config.system.build.toplevel;
                vps-staging = self.nixosConfigurations.vps-staging.config.system.build.toplevel;
            };

            nixosConfigurations =
                let
                    mkHost =
                        path:
                        nixpkgs.lib.nixosSystem rec {
                            system = "x86_64-linux";
                            pkgs = pkgsLinux;
                            specialArgs = {
                                inherit inputs system self;
                                customUtils = utils;
                            };

                            modules = [ path ];
                        };
                in
                {
                    "vps" = mkHost ./nixos/hosts/vps;
                    "vps-staging" = mkHost ./nixos/hosts/vps-staging;
                };

            colmenaHive = colmena.lib.makeHive {
                meta = {
                    # Single instantiation, shared by every x86_64-linux node.
                    # Calling `mkPkgs "x86_64-linux"` again for `nodeNixpkgs`
                    # would evaluate nixpkgs a second time for no benefit.
                    nixpkgs = pkgsLinux;
                    specialArgs = {
                        inherit inputs self;
                        customUtils = utils;
                    };

                    nodeSpecialArgs = {
                        vps.system = "x86_64-linux";
                        vps-staging.system = "x86_64-linux";
                    };
                };

                vps = {
                    deployment = {
                        targetHost = "polyfrost-vps";
                        targetUser = "root";
                        targetPort = 22;
                    };

                    imports = [ ./nixos/hosts/vps ];
                };

                vps-staging = {
                    deployment = {
                        targetHost = "polyfrost-vps-staging";
                        targetUser = "root";
                        targetPort = 22;
                    };

                    imports = [ ./nixos/hosts/vps-staging ];
                };
            };

            nixosModules.default = import ./nixos/modules;
        }
        // (flake-utils.lib.eachDefaultSystem (
            system:
            let
                pkgs = mkPkgs system;
                treefmt = treefmt-nix.lib.evalModule pkgs ./treefmt.nix;
                treefmt-wrapper = treefmt.config.build.wrapper;
            in
            {
                devShells.default = pkgs.mkShellNoCC {
                    packages = [
                        nixos-anywhere.packages.${system}.default
                        treefmt-wrapper
                    ]
                    ++ (with pkgs; [
                        just
                        age
                        sops
                        geoipupdate
                        yq
                        openssl
                        pkgs.colmena
                        # vector
                    ]);
                };

                formatter = treefmt-wrapper;
                checks = {
                    formatting = treefmt.config.build.check self;
                    vector =
                        let
                            vector = lib.getExe pkgs.vector;
                            format = pkgs.formats.json { };
                            vpsCfg = self.nixosConfigurations.vps.config;
                            containerCfg = vpsCfg.containers.vector.config;
                            cfg = format.generate "vector.json" (
                                lib.recursiveUpdate containerCfg.services.vector.settings {
                                    enrichment_tables.geolite2_city = {
                                        path = "./nixos/hosts/vps/config/services/vector/geoip/GeoLite2-City.mmdb";
                                        type = "geoip";
                                    };
                                }
                            );
                        in
                        pkgs.writeShellScriptBin "run-vector-tests" ''
                            ${vector} test ${cfg}
                        '';
                };

                packages = {
                    # Re-export a kexec image locked on the flake's version of nixos-images
                    kexec-image = inputs.nixos-images.packages.${system}.kexec-installer-nixos-stable-noninteractive;
                }
                // lib.optionalAttrs (system == "aarch64-darwin") {
                    linux-builder = pkgs.darwin.linux-builder-vz.override {
                        modules = [
                            {
                                virtualisation = {
                                    cores = 8;
                                    darwin-builder = {
                                        memorySize = 12 * 1024;
                                        diskSize = 50 * 1024;
                                    };
                                };
                            }
                        ];
                    };
                };
            }
        ));

    nixConfig = {
        extra-substituters = [
            "https://nix-community.cachix.org"
            "https://colmena.cachix.org"
            "https://polyfrost.cachix.org"
        ];
        extra-trusted-public-keys = [
            "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
            "colmena.cachix.org-1:7BzpDnjjH8ki2CT3f6GdOk7QAzPOl+1t3LvTLXqYcSg="
            "polyfrost.cachix.org-1:fDpH46ULMhZsXOIu9JuiXBQUx1Z5cQsfOxXzd8Gvd20="
        ];
    };
}
