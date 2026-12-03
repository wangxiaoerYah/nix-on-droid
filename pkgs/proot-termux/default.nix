# Copyright (c) 2019-2024, see AUTHORS. Licensed under MIT License, see LICENSE.

{ stdenv
, fetchurl
, talloc
, static ? true
, outputBinaryName ? "proot-static"
,
}:

stdenv.mkDerivation {
  pname = "proot-termux";
  version = "unstable-2026-11-24";

  # 用 tarball 而不是 fetchFromGitHub 目录：unpack 走 tar，不调用 cp --preserve=mode，
  # 因此旧 proot（fchmodat2 bug）也能在设备上构建出修复版 proot，实现自举。
  src = fetchurl {
    url = "https://github.com/termux/proot/archive/c0b2d098469a64a88c0a7e240b1a1dc252988cdb.tar.gz";
    hash = "sha256-GS2k7mWo7nN2gGm6Iyxwb5eiAChk5tKeo1AkB1Upq/0=";
  };

  # ashmem.h is rather small, our needs are even smaller, so just define these:
  preConfigure = ''
    mkdir -p fake-ashmem/linux; cat > fake-ashmem/linux/ashmem.h << EOF
    #include <linux/limits.h>
    #include <linux/ioctl.h>
    #include <string.h>
    #define __ASHMEMIOC 0x77
    #define ASHMEM_NAME_LEN 256
    #define ASHMEM_SET_NAME _IOW(__ASHMEMIOC, 1, char[ASHMEM_NAME_LEN])
    #define ASHMEM_SET_SIZE _IOW(__ASHMEMIOC, 3, size_t)
    #define ASHMEM_GET_SIZE _IO(__ASHMEMIOC, 4)
    EOF
    substituteInPlace src/arch.h --replace \
      '#define HAS_LOADER_32BIT true' \
      ""
    ! (grep -F '#define HAS_LOADER_32BIT' src/arch.h)
  '';
  buildInputs = [ talloc ];
  patches = [ ./detranslate-empty.patch ];
  makeFlags = [
    "-Csrc"
    "V=1"
  ];
  CFLAGS = [
    "-O3"
    "-I../fake-ashmem"
  ]
  ++ (if static then [ "-static" ] else [ ]);
  LDFLAGS = if static then [ "-static" ] else [ ];
  preInstall = "${stdenv.cc.targetPrefix}strip src/proot";
  installPhase = "install -D -m 0755 src/proot $out/bin/${outputBinaryName}";
}
