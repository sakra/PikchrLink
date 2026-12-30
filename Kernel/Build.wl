(* Compiles the PikchrLink library. Used when the paclet loads and by
   Scripts/Build.wls. *)

PikchrLink`Private`libraryName = "PikchrLink." <>
  Switch[$OperatingSystem, "MacOSX", "dylib", "Windows", "dll", _, "so"];

PikchrLink`Private`sourceFiles[root_] :=
  FileNameJoin[{root, "CSource", #}] & /@ {"PikchrLink.c", "pikchr.c"};

(* The library inside the paclet. *)
PikchrLink`Private`bundledLibrary[root_] :=
  FileNameJoin[{root, "LibraryResources", $SystemID, PikchrLink`Private`libraryName}];

(* The library for a paclet that cannot be written to. The directory is named
   after the sources, so that changed sources are compiled again. *)
PikchrLink`Private`userLibrary[root_] := FileNameJoin[{$UserBaseDirectory,
  "ApplicationData", "PikchrLink",
  Hash[StringJoin[ReadString /@ PikchrLink`Private`sourceFiles[root]], "SHA256", "HexString"],
  $SystemID, PikchrLink`Private`libraryName}];

(* The library for a kernel that cannot load the one above, typically because it
   was built by a newer Wolfram version. *)
PikchrLink`Private`versionLibrary[root_] :=
  With[{user = PikchrLink`Private`userLibrary[root]},
    FileNameJoin[{DirectoryName[user],
      "Wolfram-" <> ToString[Round[10 $VersionNumber]],
      PikchrLink`Private`libraryName}]
  ];

(* True if the paclet has a library that is not older than the sources. *)
PikchrLink`Private`bundledCurrentQ[root_] :=
  With[{library = PikchrLink`Private`bundledLibrary[root]},
    FileExistsQ[library] &&
    NoneTrue[PikchrLink`Private`sourceFiles[root],
      AbsoluteTime[FileDate[#]] > AbsoluteTime[FileDate[library]] &]
  ];

PikchrLink`Private`writableQ[directory_] :=
  Quiet[
    Module[{probe = FileNameJoin[{directory, "write-test-" <> CreateUUID[]}], stream},
      If[!DirectoryQ[directory],
        CreateDirectory[directory, CreateIntermediateDirectories -> True]];
      stream = OpenWrite[probe];
      If[Head[stream] === OutputStream,
        Close[stream]; DeleteFile[probe]; True,
        False]
    ]
  ];

(* The library to load or build: the paclet's own if it is current or can be
   rebuilt, otherwise the one in the user directory. *)
PikchrLink`Private`libraryFile[root_] :=
  If[PikchrLink`Private`bundledCurrentQ[root] ||
     PikchrLink`Private`writableQ[DirectoryName[PikchrLink`Private`bundledLibrary[root]]],
    PikchrLink`Private`bundledLibrary[root],
    PikchrLink`Private`userLibrary[root]
  ];

(* True if the library to load still has to be built. *)
PikchrLink`Private`libraryOutdatedQ[root_] :=
  With[{library = PikchrLink`Private`libraryFile[root]},
    If[library === PikchrLink`Private`bundledLibrary[root],
      !PikchrLink`Private`bundledCurrentQ[root],
      !FileExistsQ[library]]
  ];

(* An explanation to add to a build error, or "". CCompilerDriver runs a batch
   file from the current directory by its bare name, which Windows refuses if
   this variable is set. It is a security setting, so it is left as it is. *)
PikchrLink`Private`buildHint[] :=
  If[$OperatingSystem === "Windows" &&
     Environment["NoDefaultCurrentDirectoryInExePath"] =!= $Failed,
    " The environment variable NoDefaultCurrentDirectoryInExePath is set, which stops the compiler from running. Remove it, then start Wolfram again.",
    ""
  ];

(* Returns the library path, or $Failed. *)
PikchrLink`Private`buildLibrary[root_] :=
  PikchrLink`Private`buildLibrary[root, PikchrLink`Private`libraryFile[root]];

(* CreateLibrary removes an existing library when compiling fails, so it builds in
   a new subdirectory, and the result replaces the old library only on success. *)
PikchrLink`Private`buildLibrary[root_, file_, options___] :=
  Module[{target = DirectoryName[file], temporary, library, result = $Failed},
    Needs["CCompilerDriver`"];
    temporary = FileNameJoin[{target, "build-" <> CreateUUID[]}];
    CreateDirectory[temporary, CreateIntermediateDirectories -> True];
    library = CCompilerDriver`CreateLibrary[
      PikchrLink`Private`sourceFiles[root], "PikchrLink",
      "TargetDirectory" -> temporary, options,
      "Libraries" -> If[$OperatingSystem === "Windows", {}, {"m"}]
    ];
    If[StringQ[library],
      (* Removing the old file first leaves a loaded copy of it intact. *)
      If[FileExistsQ[file], Quiet[DeleteFile[file]]];
      If[!FileExistsQ[file] && StringQ[RenameFile[library, file]], result = file]
    ];
    Quiet[DeleteDirectory[temporary, DeleteContents -> True]];
    result
  ];
