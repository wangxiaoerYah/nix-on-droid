{ self
, home-manager
,
}:

{ pkgs
, modules ? [ ]
, extraSpecialArgs ? { }
, home-manager-path ? home-manager.outPath
, # deprecated:
  config ? null
, extraModules ? null
, system ? null
, # pkgs.stdenv.hostPlatform.system is used to detect user's arch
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
  throw
    (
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
      import ../modules {
        inherit targetSystem home-manager-path pkgs;
        extraSpecialArgs = {
          inherit prootStatic;
        }
        // extraSpecialArgs;
        config.imports = modules;
        isFlake = true;
      }
    )
