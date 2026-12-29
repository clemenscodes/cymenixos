# PINCE

The source of PINCE is named by its revision, because upstream has deleted the tag of this version.
`libptrscan` is the last commit of the branch `pince_fix_32` of PointerSearcher-X. The phases of the
package follow `install.sh` and `ci/package.sh` of upstream. `wrapGAppsHook` does not add the typelib
of GTK, so the wrapper names it.
