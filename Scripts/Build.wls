#!/usr/bin/env wolframscript
(* Rebuilds the PikchrLink library for the current platform. The paclet also does
   this on loading when the library is missing or out of date. *)
root = ParentDirectory[DirectoryName[ExpandFileName[$InputFileName]]];
Get[FileNameJoin[{root, "Kernel", "Build.wl"}]];
library = PikchrLink`Private`buildLibrary[root];
If[library === $Failed, Print["Build failed.", PikchrLink`Private`buildHint[]]; Exit[1]];
Print["Built ", library];
