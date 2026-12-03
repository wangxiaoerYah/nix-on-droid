{
  description = "Nix-enabled environment for your Android device";

  inputs = {
    nixpkgs-unstable.url = "https://channels.nixos.org/nixos-unstable-small/nixexprs.tar.zst";

    # bootstrap/cross 用的 nixpkgs 固定在 pkgs/bootstrap-nixpkgs.nix（代码 pin，不是 input），
    # 外部 follows/override 无法改变其 derivation，核心依赖不会因下游更新重编译。
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    nix-formatter-pack = {
      url = "github:Gerschtli/nix-formatter-pack";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
      inputs.nmd.follows = "nmd";
    };

    nmd = {
      url = "sourcehut:~rycee/nmd";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
  };

  outputs =
    {
      self,
      nixpkgs-unstable,
      home-manager,
      nix-formatter-pack,
      nmd,
    }:
    let
      forEachSystem = nixpkgs-unstable.lib.genAttrs [
        "aarch64-linux"
        "x86_64-linux"
      ];

      overlay = nixpkgs-unstable.lib.composeManyExtensions (import ./overlays);

      formatterPackArgsFor = forEachSystem (system: {
        nixpkgs = nixpkgs-unstable;
        inherit system;
        checkFiles = [ ./. ];

        config.tools = {
          deadnix = {
            enable = true;
            noLambdaPatternNames = true;
          };
          nixpkgs-fmt.enable = true;
          statix.enable = true;
        };
      });
    in
    {
      apps = forEachSystem (system: {
        default = self.apps.${system}.nix-on-droid;

        nix-on-droid = {
          type = "app";
          program = "${self.packages.${system}.nix-on-droid}/bin/nix-on-droid";
        };

        deploy = {
          type = "app";
          program = toString (
            import ./scripts/deploy.nix {
              nixpkgs = nixpkgs-unstable;
              inherit system;
            }
          );
        };
      });

      checks = forEachSystem (system: {
        nix-formatter-pack-check = nix-formatter-pack.lib.mkCheck formatterPackArgsFor.${system};
      });

      formatter = forEachSystem (
        system: nix-formatter-pack.lib.mkFormatter formatterPackArgsFor.${system}
      );

      lib.nixOnDroidConfiguration =
        {
          pkgs,
          modules ? [ ],
          extraSpecialArgs ? { },
          home-manager-path ? home-manager.outPath,
          # deprecated:
          config ? null,
          extraModules ? null,
          system ? null, # pkgs.stdenv.hostPlatform.system is used to detect user's arch
        }:
        let
          targetSystem = pkgs.stdenv.hostPlatform.system;
          arch = pkgs.lib.removeSuffix "-linux" targetSystem;
          # 用 derivation 而不是硬编码 store 路径：activation 会把它当真实依赖，
          # switch 时自动 build/substitute，实现 proot 滚动升级。
          prootStatic = self.packages.${targetSystem}."prootTermux-${arch}";
        in
        if
          !(builtins.elem targetSystem [
            "aarch64-linux"
            "x86_64-linux"
          ])
        then
          throw (
            "${targetSystem} is not supported; aarch64-linux / x86_64-linux "
            + "are the only currently supported system types"
          )
        else
          pkgs.lib.throwIf (config != null || extraModules != null || system != null)
            ''
              The 'nixOnDroidConfiguration' arguments

              - 'config'
              - 'extraModules'
              - 'system'

              have been removed.
              Instead of 'extraModules' use the argument 'modules'.
              The 'system' will be inferred by 'pkgs.stdenv.hostPlatform.system',
              so pass a 'pkgs = import nixpkgs { system = "aarch64-linux"; };'
              See the 22.11 release notes for more.
            ''
            (
              import ./modules {
                inherit targetSystem home-manager-path pkgs;
                extraSpecialArgs = {
                  inherit prootStatic;
                }
                // extraSpecialArgs;
                config.imports = modules;
                isFlake = true;
              }
            );

      overlays.default = overlay;

      packages = forEachSystem (
        system:
        let
          flattenArch =
            arch: derivationAttrset:
            nixpkgs-unstable.lib.attrsets.mapAttrs' (
              name: drv: nixpkgs-unstable.lib.attrsets.nameValuePair (name + "-" + arch) drv
            ) derivationAttrset;
          perArchCustomPkgs =
            arch:
            flattenArch arch
              (import ./pkgs {
                _nativeSystem = system; # system to cross-compile from
                system = "${arch}-linux"; # system to cross-compile to
                nixpkgs = import ./pkgs/bootstrap-nixpkgs.nix;
              }).customPkgs;
        in
        {
          nix-on-droid = nixpkgs-unstable.legacyPackages.${system}.callPackage ./nix-on-droid { };
        }
        // (perArchCustomPkgs "aarch64")
        // (perArchCustomPkgs "x86_64")
      );

      templates = {
        default = self.templates.minimal;

        minimal = {
          path = ./templates/minimal;
          description = "Minimal example of Nix-on-Droid system config.";
        };

        home-manager = {
          path = ./templates/home-manager;
          description = "Minimal example of Nix-on-Droid system config with home-manager.";
        };

        advanced = {
          path = ./templates/advanced;
          description = "Advanced example of Nix-on-Droid system config with home-manager.";
        };
      };
    };
}
