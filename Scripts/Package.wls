#!/usr/bin/env wolframscript
(* Packages PikchrLink as build/PikchrLink-<version>.paclet, including the library
   for the current platform, on a Mac for both processors. An existing archive of that version is replaced. *)
root = ParentDirectory[DirectoryName[ExpandFileName[$InputFileName]]];
Get[FileNameJoin[{root, "Kernel", "Build.wl"}]];

If[PikchrLink`Private`libraryOutdatedQ[root] &&
   PikchrLink`Private`buildLibrary[root] === $Failed,
  Print["Build failed.", PikchrLink`Private`buildHint[]]; Exit[1]
];

(* On a Mac, also build for the other processor, so that one archive serves both.
   It is always rebuilt, because loading the paclet here never updates it. *)
If[$OperatingSystem === "MacOSX",
  other = If[$SystemID === "MacOSX-ARM64", "MacOSX-x86-64", "MacOSX-ARM64"];
  If[PikchrLink`Private`buildLibrary[root,
       FileNameJoin[{root, "LibraryResources", other, PikchrLink`Private`libraryName}],
       "TargetSystemID" -> other] === $Failed,
    Print["Build for ", other, " failed."]; Exit[1]
  ]
];

(* Stage only the paclet's own files, to keep .git and the tests out. *)
temp = CreateDirectory[];
stage = CreateDirectory[FileNameJoin[{temp, "PikchrLink"}]];
Scan[CopyFile[FileNameJoin[{root, #}], FileNameJoin[{stage, #}]] &,
  {"PacletInfo.wl", "LICENSE", "THIRD-PARTY-NOTICES.md"}];
Scan[CopyDirectory[FileNameJoin[{root, #}], FileNameJoin[{stage, #}]] &,
  {"Kernel", "CSource", "LibraryResources", "Documentation"}];

(* Index the pages so that Documentation Center search finds them. Paclet indexes
   are looked up in SearchIndex/<index format version>. The indexer
   warns about fields that do not apply to these pages. *)
Needs["DocumentationSearch`"];
docs = FileNameJoin[{stage, "Documentation", "English"}];
Quiet[
  DocumentationSearch`CreateDocumentationIndex[docs, FileNameJoin[{docs, "SearchIndex"}], "5",
    "UseWolframLanguageData" -> False, "StoreWolframLanguageDataInCache" -> False],
  {CreateSearchIndex::cdft, CreateSearchIndex::uf}
];
If[!FileExistsQ[FileNameJoin[{docs, "SearchIndex", "5", "indexMetadata.wl"}]],
  Print["Indexing the documentation failed."]; Exit[1]
];

output = FileNameJoin[{root, "build"}];
If[!DirectoryQ[output], CreateDirectory[output]];
archive = CreatePacletArchive[stage, output];
DeleteDirectory[temp, DeleteContents -> True];

If[!StringQ[archive], Print["Packaging failed."]; Exit[1]];
Print["Created ", archive];
