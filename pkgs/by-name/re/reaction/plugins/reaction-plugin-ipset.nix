{
  ipset,
  llvmPackages_21,
  pkg-config,
  rustPlatform,
  reaction,
  ...
}:
reaction.mkReactionPlugin "reaction-plugin-ipset" {
  buildInputs = [ ipset ];
  nativeBuildInputs = [
    # bindgen 0.70.1 fails with libclang >= 22 (generates 1-byte opaque structs)
    (rustPlatform.bindgenHook.override { clang = llvmPackages_21.clang; })
    pkg-config
  ];
}
