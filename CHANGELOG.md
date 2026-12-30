# Changelog

## 0.1.0-prerelease (2026-12-30)

First release.

- `Pikchr` and `PikchrSVG`, with dark mode, CSS class and background options
- `Import` and `Export` of `.pikchr` files
- `SymbolicPikchr`: diagrams as Wolfram expressions
- Library compiled on load from the bundled Pikchr source
- Library compiled again if the existing one cannot be loaded, for example one
  built by a newer Wolfram version
- On Linux, labels use the DejaVu fonts when installed, so that bold and
  monospace labels show as such
- Wolfram's own arrow characters, such as `\[Rule]`, are shown as Unicode arrows
- Warnings for files that are not UTF-8, and for an old library used after a
  failed rebuild
- Diagrams that set `scale` are shown in full at the scaled size
- Dashed and dotted lines are kept in graphics
- Documentation pages and an example notebook
- Requires Wolfram 14.0 or later

Built and tested on `MacOSX-x86-64` and `Linux-x86-64`
(Linux without the notebook front end). Tests also pass with Wolfram 14.0 to
15.0 on `MacOSX-ARM64`, `Windows-x86-64` and `Linux-x86-64` under WSL (Ubuntu),
and with Wolfram Engine 14.3 and 15.0 on `Linux-ARM64`. The example notebook
evaluates in the notebook front end with Wolfram 14.0 to 15.0 on
`Windows-x86-64` and `Linux-x86-64` under WSL.
