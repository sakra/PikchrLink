(* Compiles the PikchrLink library. Used when the paclet loads and by
   Scripts/Build.wls. *)

PikchrLink`Private`libraryFile[root_] := FileNameJoin[{root, "LibraryResources", $SystemID,
  "PikchrLink." <> Switch[$OperatingSystem, "MacOSX", "dylib", "Windows", "dll", _, "so"]}];

PikchrLink`Private`sourceFiles[root_] :=
  FileNameJoin[{root, "CSource", #}] & /@ {"PikchrLink.c", "pikchr.c"};

(* True if there is no library for this platform, or a source is newer. *)
PikchrLink`Private`libraryOutdatedQ[root_] :=
  With[{library = PikchrLink`Private`libraryFile[root]},
    !FileExistsQ[library] ||
    AnyTrue[PikchrLink`Private`sourceFiles[root],
      AbsoluteTime[FileDate[#]] > AbsoluteTime[FileDate[library]] &]
  ];

(* Returns the library path, or $Failed. *)
PikchrLink`Private`buildLibrary[root_] :=
  Module[{target = DirectoryName[PikchrLink`Private`libraryFile[root]], library},
    Needs["CCompilerDriver`"];
    If[!DirectoryQ[target], CreateDirectory[target, CreateIntermediateDirectories -> True]];
    library = CCompilerDriver`CreateLibrary[
      PikchrLink`Private`sourceFiles[root], "PikchrLink",
      "TargetDirectory" -> target,
      "Libraries" -> If[$OperatingSystem === "Windows", {}, {"m"}]
    ];
    If[StringQ[library], library, $Failed]
  ];
