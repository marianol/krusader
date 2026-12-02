# KRUSADER ca65 port: source changes

Changes made to `Krusader 1.3 65C02.asm` and `krusader 1.3.asm` so they assemble with ca65.

- Dot-prefixed local labels (`.NEXT`) are now ca65 cheap local labels (`@NEXT`).
- `.ascii` is now `.byte`, and `.start` is removed.
- `.org` jumps forward to `$FF00`, `$FFDC` and `$FFFA` are now `.res addr-*` padding.
- A few zero-page expressions were adjusted to avoid range errors (`<(IOBUF-1),X`, `#<-1`, and similar).
- `.setcpu` and `.feature labels_without_colons` were added after the header comment.
- `.if`/`.else`/`.endif` lines were moved to column 0.
