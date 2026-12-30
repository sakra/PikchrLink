(* Registers the "Pikchr" import and export format. An installed paclet loads this
   file at kernel startup, so it stays small: PikchrLink itself, and with it the
   library, is only loaded when the format is first used. *)
BeginPackage["PikchrLink`Formats`"];
Begin["`Private`"];

importSource[args___] := (Needs["PikchrLink`"]; PikchrLink`Private`importSource[args]);
importSVG[args___] := (Needs["PikchrLink`"]; PikchrLink`Private`importSVG[args]);
importGraphics[args___] := (Needs["PikchrLink`"]; PikchrLink`Private`importGraphics[args]);
exportSource[args___] := (Needs["PikchrLink`"]; PikchrLink`Private`exportSource[args]);

ImportExport`RegisterImport["Pikchr",
  {"Source" :> importSource, "SVGString" :> importSVG, importGraphics},
  "AvailableElements" -> {"Graphics", "Source", "SVGString"},
  "DefaultElement" -> "Graphics",
  "Options" -> {"DarkMode", "CSSClass"}
];
ImportExport`RegisterExport["Pikchr", exportSource];

(* Recognize the .pikchr extension. RegisterFormat's "Extensions" option is not
   picked up in Wolfram 16.0, so this uses an internal function. If that goes
   away, the format has to be named explicitly. *)
FileFormat;
If[Names["FileFormatDump`UpdateFileNamePatterns"] =!= {},
  FileFormatDump`UpdateFileNamePatterns["Pikchr", {"*.pikchr"}]
];

End[];
EndPackage[];
