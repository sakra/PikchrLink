# PikchrLink

PikchrLink is a Wolfram Language interface to the [Pikchr](https://pikchr.org/) markup language for diagrams in technical documentation.

This is an early prototype, built and tested on `MacOSX-x86-64` and `Linux-x86-64`. The tests also pass with Wolfram 13.3, 14.0, 14.3 and 15.0 on `MacOSX-ARM64`, and with Wolfram Engine 14.3 and 15.0 on `Linux-ARM64`. They also pass with Wolfram 13.3, 14.0, 14.1, 14.2, 14.3 and 15.0 on `Windows-x86-64`, and with the same versions on `Linux-x86-64` under WSL (Ubuntu). With these versions, the example notebook also evaluates without messages in the notebook front end on Windows and on Linux under WSL.

## Installation

Download `PikchrLink-0.1.0-prerelease.paclet` from the [v0.1.0-prerelease release](https://github.com/sakra/PikchrLink/releases/tag/v0.1.0-prerelease) and install the file:

```wolfram
PacletInstall["/path/to/PikchrLink-0.1.0-prerelease.paclet"]
Needs["PikchrLink`"]
```

While the repository is private, downloading needs access to it, for example with the [GitHub CLI](https://cli.github.com/):

```sh
gh release download v0.1.0-prerelease -R sakra/PikchrLink
```

Once the repository is public, `PacletInstall` can also install directly from the release:

```wolfram
PacletInstall["https://github.com/sakra/PikchrLink/releases/download/v0.1.0-prerelease/PikchrLink-0.1.0-prerelease.paclet"]
```

Or clone the repository and load it as described under Usage.

## Requirements

- Wolfram Language (`PacletInfo.wl` declares 13.0+, not yet verified below 13.3)
- A C compiler that `CCompilerDriver` can find
- On Windows, the environment variable `NoDefaultCurrentDirectoryInExePath` must not be set while the library is compiled. With it, the build fails with `'PikchrLink.bat' is not recognized`. Some tools set it in the shells they start.
- On Linux, an installed font for the labels. `Pikchr` uses DejaVu Serif and DejaVu Sans Mono if `fc-match` finds them, and otherwise the default serif and monospace fonts it reports. With a variable default font, such as Noto, bold labels can look regular, so installing the DejaVu fonts is recommended. Italic labels also need the italic font files, which on Ubuntu are in `fonts-dejavu-extra`; without them, italic labels can look upright.

Pikchr does not need to be installed. Its source, `CSource/pikchr.c`, is compiled into the paclet's library.

## Build

The paclet compiles its library when it is loaded, if there is none for your platform yet or the C sources are newer. The first load therefore takes a little longer. If the paclet directory is read-only, the library goes to `ApplicationData/PikchrLink/` under `$UserBaseDirectory` instead, in a directory named after a hash of the sources. Old directories there are not removed.

A library built by a newer Wolfram version may not load in an older one, for example when the paclet was packaged with the newer version. The older version then compiles its own copy on first use, in a `Wolfram-<version>` subdirectory there, and leaves the paclet's library as it is.

To rebuild by hand, run this from the repository root:

```sh
wolframscript -file Scripts/Build.wls
```

The library goes to `LibraryResources/<SystemID>/`. Restart the kernel before rebuilding a library that is already loaded.

## Documentation

The paclet has a guide page and pages for `Pikchr`, `PikchrSVG` and the `"Pikchr"` format in `Documentation/`. They are generated, with real example output, by:

```sh
wolframscript -file Scripts/BuildDocs.wls
```

## Package

To create an installable paclet archive:

```sh
wolframscript -file Scripts/Package.wls
```

This writes `build/PikchrLink-<version>.paclet`, replacing an existing archive of the same version. It also indexes the documentation for search, which only the installed paclet has. It contains the library for the current platform only; other platforms compile it on first load. Install it with `PacletInstall`:

```wolfram
PacletInstall["/path/to/PikchrLink/build/PikchrLink-0.1.0-prerelease.paclet"]
```

## Usage

Load the paclet from your clone of the repository:

```wolfram
PacletDirectoryLoad["/path/to/PikchrLink"];
Needs["PikchrLink`"];
```

`Pikchr` renders a diagram as `Graphics`:

```wolfram
Pikchr["arrow; box \"Hello\"; arrow"]
```

`PikchrSVG` returns the SVG as a string:

```wolfram
svg = PikchrSVG["box \"Hello\""];
Export["hello.svg", svg, "Text", CharacterEncoding -> "UTF-8"]
```

Both functions also accept a file, which is read as UTF-8:

```wolfram
Pikchr[File["diagram.pikchr"]]
```

### Import and Export

Once the paclet is installed, `.pikchr` files work with `Import` and `Export` without loading anything first. With `PacletDirectoryLoad`, call ``Needs["PikchrLink`"]`` first.

```wolfram
Export["diagram.pikchr", "box \"Hello\""]        (* writes Pikchr source *)
Import["diagram.pikchr"]                          (* Graphics *)
Import["diagram.pikchr", "Source"]                (* Pikchr source *)
Import["diagram.pikchr", "SVGString"]             (* SVG *)
```

The format name is `"Pikchr"`, for files with another extension. Only source strings can be exported; graphics cannot be converted to Pikchr. The element is called `"SVGString"` because `"SVG"` would be read as the SVG file format.

Recognizing the `.pikchr` extension relies on an internal Wolfram function. If a future version drops it, name the format explicitly: `Import["diagram.pikchr", "Pikchr"]`.

### Options

| Option | Default | Meaning |
| --- | --- | --- |
| `"DarkMode"` | `Automatic` for `Pikchr`, `False` for `PikchrSVG` | Invert colors for dark backgrounds |
| `"CSSClass"` | `None` | `class` attribute of the `<svg>` element (letters, digits, `_`, `-`, spaces) |

With `"DarkMode" -> Automatic`, the diagram follows the notebook's appearance, which comes from the Light/Dark setting in the Wolfram preferences (including "System setting"). It is decided when the cell is evaluated, so re-evaluate after switching. In scripts, without a notebook, `Automatic` means light. This also applies to `Import` of a `.pikchr` file.

`Pikchr` also has a `Background` option. Its default, `Automatic`, adds a dark gray background in dark mode and none otherwise. Use `Background -> None` to keep dark-mode graphics transparent. The SVG from `PikchrSVG` is always transparent.

```wolfram
PikchrSVG["box \"Hello\"", "DarkMode" -> True, "CSSClass" -> "diagram"]
```

### Errors

Problems are reported as a `Failure`. For invalid Pikchr source its tag is `"PikchrSyntaxError"`, and its message is the one from Pikchr:

```wolfram
result = PikchrSVG["box ("];
result["Tag"]
First[result["MessageParameters"]]
```

Other tags include `"PikchrFileNotFound"`, `"PikchrInvalidOption"`, and `"PikchrImportError"` when Wolfram cannot import the SVG, for example because a label contains control characters.

HTML entities in labels, such as `&rarr;`, are converted to numeric character references so that the SVG is valid XML.

Files are read as UTF-8, with or without a byte order mark. A file that is not valid UTF-8 is still read, byte by byte, with the warning `Pikchr::utf8`. If the C sources change and the library cannot be rebuilt, `Pikchr::stale` says that the old one is in use.

Wolfram's own arrow characters, such as `\[Rule]` and `\[Implies]`, are replaced by the corresponding Unicode arrows, because fonts do not contain them.

Pikchr writes spaces inside labels as non-breaking spaces. Keep this in mind when searching the SVG for label text.

## Example notebook

[Examples/PikchrLink.nb](Examples/PikchrLink.nb) walks through rendering, files and symbolic diagrams. Open it in Wolfram from a clone of this repository and evaluate the first cell. It is generated by `Scripts/BuildExamples.wls`.

## Symbolic diagrams

``PikchrLink`SymbolicPikchr` `` builds diagrams from Wolfram expressions, similar to ``SymbolicC` ``. It covers a core subset of Pikchr.

```wolfram
Needs["PikchrLink`SymbolicPikchr`"];

diagram = PikchrDiagram[{
  PikchrLabel["A", PikchrBox["Start", "Fit" -> True]],
  PikchrArrow[],
  PikchrLabel["B", PikchrCircle["End"]],
  PikchrArrow["From" -> PikchrAnchor["A", "South"], "Down" -> 0.3, "Then" -> True,
    "Right" -> PikchrEvenWith["B"], "Then" -> True, "To" -> PikchrAnchor["B", "South"]]
}];

ToPikchrString[diagram]   (* Pikchr source *)
Pikchr[diagram]           (* Graphics *)
```

`PikchrSVG` and `Export` to a `.pikchr` file also accept a `PikchrDiagram`. Label text is quoted and escaped. `PikchrRaw["..."]` inserts Pikchr verbatim for anything not covered, so do not build it from untrusted text. It also has containers, variables, arithmetic expressions and macros:

```wolfram
step = PikchrVariable["step"];

PikchrDiagram[{
  PikchrSet["step", 0.6],
  PikchrDefine["node", {PikchrBox[PikchrArgument[1], "Fit" -> True]}],
  PikchrLabel["C", PikchrContainer[{PikchrMacro["node", "input"]}]],
  PikchrArrow["From" -> PikchrAnchor["C", "South"], "Down" -> 2 step]
}]
```

Pikchr source cannot be read back into expressions. The `PikchrDiagram` reference page lists all objects, attributes, positions and limits.

## Tests

Run in the Wolfram Language from the repository root:

```wolfram
TestReport["Tests/PikchrLink.wlt"]
TestReport["Tests/SymbolicPikchr.wlt"]
```

For the Pikchr language itself, see the [Pikchr documentation](https://pikchr.org/home/doc/trunk/doc/userman.md).

## License

PikchrLink is licensed under the [MIT License](LICENSE). The bundled Pikchr source has its own license, see [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md). Changes are listed in [CHANGELOG.md](CHANGELOG.md).
