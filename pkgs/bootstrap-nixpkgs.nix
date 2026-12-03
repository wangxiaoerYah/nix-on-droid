# 固定在代码里的 bootstrap nixpkgs 源。
# 刻意不做成 flake input：外部无法通过 follows / override 改变它，
# 因此 cross 工具链、talloc-static、proot-termux、nix-directory 的 derivation
# 不受任何下游 flake 更新影响，store/NAR 保持稳定。
# 升级方式：手动改 url + sha256（一次显式决定）。
fetchTarball {
  url = "https://releases.nixos.org/nixos/26.11-small/nixos-26.11.943.4691ae751d04/nixexprs.tar.zst";
  sha256 = "sha256-JM2UHOO4esyZ0rAmxE5HeQ6EqDN3A2qFppyz6teMEE8=";
}
