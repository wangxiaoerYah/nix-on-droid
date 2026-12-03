# Copyright (c) 2019-2024, see AUTHORS. Licensed under MIT License, see LICENSE.

{
  lib,
  stdenv,
  targetSystem,
}:

let
  arch = lib.strings.removeSuffix "-linux" targetSystem;
in
{
  localSystem = {
    system = stdenv.hostPlatform.system;
  };

  crossSystem = {
    config = "${arch}-unknown-linux-android";
    androidSdkVersion = "32";
    androidNdkVersion = "27";
    libc = "bionic";
    useAndroidPrebuilt = false;
    useLLVM = true;
    isStatic = true;
  };
}
