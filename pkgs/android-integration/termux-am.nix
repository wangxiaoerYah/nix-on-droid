# Copyright (c) 2019-2024, see AUTHORS. Licensed under MIT License, see LICENSE.

{
  stdenv,
  fetchurl,
  cmake,
}:

let
  appPath = "/data/data/com.termux.nix/files/apps/com.termux.nix";
  socketPath = "${appPath}/termux-am/am.sock";
in
stdenv.mkDerivation rec {
  name = "termux-am";
  version = "1.5.0";
  # tarball 源：unpack 走 tar，旧 proot 下也能构建（fetchFromGitHub 目录会触发 fchmodat2）
  src = fetchurl {
    url = "https://github.com/termux/termux-am-socket/archive/refs/tags/${version}.tar.gz";
    hash = "sha256-UXUCPH/WdUkkUactBrdcdy8ldoW2n+EXInuuWl5vVJQ=";
  };
  nativeBuildInputs = [ cmake ];
  patchPhase = ''
    # Header generation doesn't seem to work on android
    echo "#define SOCKET_PATH \"${socketPath}\"" > termux-am.h
    # Fix the bash link so that nix can patch it + path to termux-am-socket
    substituteInPlace termux-am.sh.in \
      --replace @TERMUX_PREFIX@/bin/bash /bin/bash \
      --replace \
        "termux-am-socket \"\$am_command_string\"" \
        "$out/bin/termux-am-socket \"\$am_command_string\""
  '';
  postInstall = ''
    # Scripts use 'am' as an alias.
    ln -s $out/bin/termux-am $out/bin/am
  '';
}
