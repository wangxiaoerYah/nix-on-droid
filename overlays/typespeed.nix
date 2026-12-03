# Copyright (c) 2019-2022, see AUTHORS. Licensed under MIT License, see LICENSE.

_self: super:

{
  typespeed = super.typespeed.overrideAttrs (_old: {
    patches = super.typespeed.patches ++ [
      ./typespeed-no-drop-priv.patch
    ];
  });
}
