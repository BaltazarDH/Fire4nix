# ROCKNIX project overrides

Copy these files into the corresponding paths in a clean ROCKNIX `next` checkout. They are project-local overrides; global ROCKNIX package recipes remain unchanged.

| Fire4Nix file | ROCKNIX destination | Reason |
|---|---|---|
| `projects/ROCKNIX/packages/graphics/harfbuzz-icu/package.mk` | `projects/ROCKNIX/packages/graphics/harfbuzz-icu/package.mk` | Export HarfBuzz ICU headers, libraries and `harfbuzz-icu.pc`. |
| `projects/ROCKNIX/packages/security/libseccomp/package.mk` | `projects/ROCKNIX/packages/security/libseccomp/package.mk` | Export libseccomp headers/library so WPE can compile its Bubblewrap sandbox integration. |
| `projects/ROCKNIX/packages/wayland/wayland-protocols/package.mk` | `projects/ROCKNIX/packages/wayland/wayland-protocols/package.mk` | Export protocol metadata/XML to satisfy WPE's `FindWaylandProtocols.cmake`. |

Each remaining override sources the original global package and removes only `-sysroot` from `PKG_BUILD_FLAGS`. ICU is deliberately not overridden: the pinned ROCKNIX project already has `projects/ROCKNIX/packages/textproc/icu/package.mk`, which unsets `PKG_BUILD_FLAGS` and exports its target development files. Adding an ICU recipe under `devel/` creates a second package named `icu` and makes the resolver abort.

The ROCKNIX resolver gives project-local package recipes precedence over global recipes. Before building, confirm there are no duplicate local package names and inspect the resolved package path.

**Do not use these overrides for other ROCKNIX projects without checking their needs.** They are intended for the Fire4Nix/WPE build on RK3326 AArch64.
