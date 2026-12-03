# Copyright (c) 2019-2024, see AUTHORS. Licensed under MIT License, see LICENSE.

{ callPackage, nixpkgs }:

let
  args = callPackage ./cross-pkgs-args.nix { };
  androidCrossOverlay = _final: prev: {
    llvmPackages_21 = prev.llvmPackages_21.overrideScope (
      lfinal: lprev:
        let
          patchCompilerRt =
            drv:
            drv.overrideAttrs (
              old:
              let
                haveLibc = old.pname == "compiler-rt-libc";
                isAndroid = lfinal.stdenv.hostPlatform.isAndroid;
              in
              {
                postPatch =
                  (old.postPatch or "")
                  + prev.lib.optionalString (!haveLibc) ''
                    substituteInPlace lib/builtins/CMakeLists.txt --replace-fail "os_version_check.c" ""
                    substituteInPlace lib/builtins/cpu_model/aarch64.c \
                      --replace-fail 'defined(__ANDROID__)' 'defined(__ANDROID__) && __has_include(<sys/auxv.h>)'
                  ''
                  + prev.lib.optionalString (haveLibc && isAndroid) ''
                    export NIX_CFLAGS_COMPILE="$NIX_CFLAGS_COMPILE -DSSIZE_MAX=__LONG_MAX__"
                    mkdir -p .dummy-libs
                    for l in log rt pthread; do printf '!<arch>\n' > .dummy-libs/lib$l.a; done
                    export NIX_LDFLAGS="-L$PWD/.dummy-libs $NIX_LDFLAGS"
                  '';

                postInstall = builtins.replaceStrings
                  [
                    "ln -s $out/lib/*/clang_rt.crtbegin-*.o $out/lib/crtbeginS.o"
                    "ln -s $out/lib/*/clang_rt.crtend-*.o $out/lib/crtendS.o"
                  ]
                  [ "" "" ]
                  (old.postInstall or "");
              }
            );
        in
        {
          compiler-rt = patchCompilerRt lprev.compiler-rt;
          compiler-rt-no-libc = patchCompilerRt lprev.compiler-rt-no-libc;
          compiler-rt-libc = patchCompilerRt lprev.compiler-rt-libc;

          libunwind = lprev.libunwind.overrideAttrs (old: {
            preConfigure =
              ''
                export NIX_CFLAGS_LINK="-unwindlib=none $NIX_CFLAGS_LINK"
                mkdir -p .dummy-lib
                printf '!<arch>\n' > .dummy-lib/libunwind.a
                export NIX_LDFLAGS="-L$PWD/.dummy-lib $NIX_LDFLAGS"
              ''
              + (old.preConfigure or "");
          });
        }
    );
  };
in
import nixpkgs (
  args
    // {
    overlays = (args.overlays or [ ]) ++ [ androidCrossOverlay ];
  }
)
