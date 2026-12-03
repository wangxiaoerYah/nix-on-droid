# Copyright (c) 2019-2024, see AUTHORS. Licensed under MIT License, see LICENSE.

{ callPackage, nixpkgs }:

let
  args = callPackage ./cross-pkgs-args.nix { };
  pkgsCross-imported = import nixpkgs args;
  pkgsCross-patched = pkgsCross-imported.applyPatches {
    name = "nixpkgs-crosscompilation-patched";
    src = nixpkgs;
    patches = [
      ./patches/compiler-rt.patch
      ./patches/compiler-rt-nolibc.patch
      ./patches/libunwind.patch
    ];
  };
  pkgsCross = import pkgsCross-patched args;
in
pkgsCross
  // {
  patchedNixpkgs = pkgsCross-patched;
}
