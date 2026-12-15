# ROCKNIX project overrides

Copy these files into the corresponding paths in a clean ROCKNIX `next` checkout. They are project-local overrides; global ROCKNIX package recipes remain unchanged.

| Fire4Nix file | ROCKNIX destination | Reason |
|---|---|---|
| `projects/ROCKNIX/packages/devel/icu/package.mk` | `projects/ROCKNIX/packages/devel/icu/package.mk` | Remove the addon recipe's `-sysroot` flag so WPE can find ICU headers, libraries and pkg-config metadata. |
| `projects/ROCKNIX/packages/graphics/harfbuzz-icu/package.mk` | `projects/ROCKNIX/packages/graphics/harfbuzz-icu/package.mk` | Export HarfBuzz ICU headers, libraries and `harfbuzz-icu.pc`. |
| `projects/ROCKNIX/packages/security/libseccomp/package.mk` | `projects/ROCKNIX/packages/security/libseccomp/package.mk` | Export libseccomp headers/library so WPE can compile its Bubblewrap sandbox integration. |
| `projects/ROCKNIX/packages/wayland/wayland-protocols/package.mk` | `projects/ROCKNIX/packages/wayland/wayland-protocols/package.mk` | Export protocol metadata/XML to satisfy WPE's `FindWaylandProtocols.cmake`. |

Each override sources the original global package and removes only `-sysroot` from `PKG_BUILD_FLAGS`. It does not change source versions, compile options or final package install behavior.

The ROCKNIX resolver gives project-local package recipes precedence over global recipes. Before building, confirm there are no duplicate local package names and inspect the resolved package path.

**Do not use these overrides for other ROCKNIX projects without checking their needs.** They are intended for the Fire4Nix/WPE build on RK3326 AArch64.
