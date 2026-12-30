#!/usr/bin/env wolframscript
(* Generates the documentation notebooks under Documentation/English, evaluating
   the examples with the paclet in this repository. Edit this script, not the
   notebooks, then run it again. *)
root = ParentDirectory[DirectoryName[ExpandFileName[$InputFileName]]];
PacletDirectoryLoad[root];
Needs["PikchrLink`"];

(* ---- cell helpers ---- *)
link[name_, uri_] := Cell[BoxData[ButtonBox[name, BaseStyle -> "Link",
  ButtonData -> "paclet:PikchrLink/" <> uri]], "InlineFormula"];
pikchr = link["Pikchr", "ref/Pikchr"];
pikchrSVG = link["PikchrSVG", "ref/PikchrSVG"];
format = link["\"Pikchr\"", "ref/format/Pikchr"];
code[s_String] := Cell[BoxData[s], "InlineFormula"];
arg[s_String] := StyleBox[s, "TI"];

usage[forms_] := Cell[TextData[Flatten[Riffle[
  {Cell["   ", "ModInfo"], Cell[BoxData[RowBox[#[[1]]]], "InlineFormula"],
    "\[LineSeparator]", #[[2]]} & /@ forms, "\n"]]], "Usage"];

note[parts__] := Cell[TextData[{parts}], "Notes"];
text[parts__] := Cell[TextData[{parts}], "ExampleText"];
group[cells_List, state_ : Open] := Cell[CellGroupData[cells, state]];

(* An input cell and the output it really produces. *)
example[input_String] :=
  Module[{result = ToExpression[input, InputForm]},
    group[{Cell[BoxData[input], "Input"],
      Cell[BoxData[ToBoxes[result, StandardForm]], "Output"]}]
  ];

section[title_, cells__] := group[{Cell[title, "ExampleSection"], cells}];

examples[cells__] := group[{Cell["Examples", "PrimaryExamplesSection"], cells}];

seeAlso[links__] := group[{Cell["See Also", "SeeAlsoSection"],
  Cell[TextData[Riffle[{links}, " \[FilledVerySmallSquare] "]], "SeeAlso"]}];

metadata[type_, uri_] := group[{Cell["Metadata", "MetadataSection"],
  Cell["Categorization", "CategorizationSection"],
  Cell[type, "Categorization"], Cell["PikchrLink", "Categorization"],
  Cell["PikchrLink`", "Categorization"], Cell["PikchrLink/" <> uri, "Categorization"]}, Closed];

(* Page summaries for the search index. *)
summaries = <|
  "PikchrLink/ref/Pikchr" -> "Pikchr renders Pikchr diagram source as graphics.",
  "PikchrLink/ref/PikchrSVG" -> "PikchrSVG converts Pikchr diagram source to an SVG string.",
  "PikchrLink/ref/format/Pikchr" -> "Import and export of .pikchr diagram files.",
  "PikchrLink/guide/PikchrLink" -> "Render diagrams written in the Pikchr markup language."
|>;

(* Documentation Center search takes titles and links from this metadata. *)
searchMetadata[cells_] :=
  Module[{title = cells[[1, 1]], categories, uri, type},
    categories = Cases[cells, Cell[c_String, "Categorization"] :> c, Infinity];
    type = First[categories];
    uri = Last[categories];
    {"context" -> "PikchrLink`", "keywords" -> {title, "PikchrLink", "Pikchr", "diagram"},
     "title" -> title, "type" -> type, "uri" -> uri, "summary" -> summaries[uri],
     "paclet" -> "PikchrLink", "label" -> "PikchrLink", "index" -> True, "language" -> "en"}
  ];

write[path_List, stylesheet_, cells_List] :=
  Module[{file = FileNameJoin[{root, "Documentation", "English", Sequence @@ path}]},
    If[!DirectoryQ[DirectoryName[file]],
      CreateDirectory[DirectoryName[file], CreateIntermediateDirectories -> True]];
    Put[Notebook[cells,
      TaggingRules -> {"Paclet" -> "PikchrLink", "Metadata" -> searchMetadata[cells]},
      StyleDefinitions -> FrontEnd`FileName[{"Wolfram"}, stylesheet]], file];
    Print["Wrote ", file]
  ];

(* ---- Pikchr ---- *)
write[{"ReferencePages", "Symbols", "Pikchr.nb"}, "Reference.nb", {
  Cell["Pikchr", "ObjectName"],
  usage[{
    {{"Pikchr", "[", arg["source"], "]"}, "renders the Pikchr source string as graphics."},
    {{"Pikchr", "[", RowBox[{"File", "[", arg["path"], "]"}], "]"}, "renders a UTF-8 file containing Pikchr source."}
  }],
  note["The following options can be given: ", code["\"DarkMode\""], ", ", code["\"CSSClass\""], " and ", code["Background"], "."],
  note[code["\"DarkMode\""], " can be ", code["True"], ", ", code["False"], " or ", code["Automatic"], " (default). ", code["Automatic"], " follows the Light/Dark appearance of the notebook at the time of evaluation; without a notebook it means light."],
  note[code["\"CSSClass\""], " sets the class attribute of the SVG element. The default is ", code["None"], "."],
  note[code["Background -> Automatic"], " (default) adds a dark gray background in dark mode and none otherwise."],
  note["Errors are returned as a ", code["Failure"], ", for example with tag ", code["\"PikchrSyntaxError\""], "."],
  examples[
    text["Render a diagram:"],
    example["Pikchr[\"arrow; box \\\"Hello\\\"; arrow\"]"],
    section["Options",
      text["Use colors for a dark background:"],
      example["Pikchr[\"box \\\"Hello\\\"; arrow; circle\", \"DarkMode\" -> True]"],
      text["Choose the background:"],
      example["Pikchr[\"box \\\"Hello\\\"\", Background -> LightYellow]"]],
    section["Possible Issues",
      text["Invalid source gives a ", code["Failure"], ":"],
      example["Pikchr[\"box (\"]"]]
  ],
  seeAlso[pikchrSVG, format],
  metadata["Symbol", "ref/Pikchr"]
}];

(* ---- PikchrSVG ---- *)
write[{"ReferencePages", "Symbols", "PikchrSVG.nb"}, "Reference.nb", {
  Cell["PikchrSVG", "ObjectName"],
  usage[{
    {{"PikchrSVG", "[", arg["source"], "]"}, "converts the Pikchr source string to an SVG string."},
    {{"PikchrSVG", "[", RowBox[{"File", "[", arg["path"], "]"}], "]"}, "converts a UTF-8 file containing Pikchr source."}
  }],
  note["The options are ", code["\"DarkMode\""], " (default ", code["False"], ") and ", code["\"CSSClass\""], " (default ", code["None"], "), as for ", pikchr, "."],
  note["The SVG has a transparent background."],
  note["HTML entities in labels are converted to numeric character references."],
  note["Spaces inside labels are written as non-breaking spaces."],
  examples[
    text["Get the beginning of the SVG for a diagram:"],
    example["StringTake[PikchrSVG[\"box \\\"Hello\\\"\"], 60]"],
    section["Options",
      text["Add a CSS class:"],
      example["StringContainsQ[PikchrSVG[\"box\", \"CSSClass\" -> \"diagram\"], \"class=\\\"diagram\\\"\"]"]]
  ],
  seeAlso[pikchr, format],
  metadata["Symbol", "ref/PikchrSVG"]
}];

(* ---- Import/Export format ---- *)
SetDirectory[CreateDirectory[]];
write[{"ReferencePages", "Formats", "Pikchr.nb"}, "Reference.nb", {
  Cell["Pikchr", "ObjectName"],
  note["Import and export of ", code[".pikchr"], " files. The format is registered by ", code["Needs[\"PikchrLink`\"]"], "."],
  note[code["Import"], " elements: ", code["\"Graphics\""], " (default), ", code["\"Source\""], " and ", code["\"SVGString\""], "."],
  note[code["Export"], " writes Pikchr source strings. Graphics cannot be exported."],
  note["Recognizing the file extension relies on an internal Wolfram function. The format can always be named: ", code["Import[file, \"Pikchr\"]"], "."],
  examples[
    text["Write a source file:"],
    example["Export[\"diagram.pikchr\", \"box \\\"Hello\\\"\"]"],
    text["Import it as graphics:"],
    example["Import[\"diagram.pikchr\"]"],
    text["Import the source:"],
    example["Import[\"diagram.pikchr\", \"Source\"]"]
  ],
  seeAlso[pikchr, pikchrSVG],
  metadata["Format", "ref/format/Pikchr"]
}];
DeleteFile["diagram.pikchr"];

(* ---- guide ---- *)
write[{"Guides", "PikchrLink.nb"}, "Reference.nb", {
  Cell["PikchrLink", "GuideTitle"],
  Cell["PikchrLink renders diagrams written in the Pikchr markup language. The library is compiled when the paclet is loaded, which requires a C compiler if no library for the platform is included.", "GuideAbstract"],
  Cell[TextData[{pikchr, " \[LongDash] render Pikchr source as graphics"}], "GuideText"],
  Cell[TextData[{pikchrSVG, " \[LongDash] convert Pikchr source to SVG"}], "GuideText"],
  Cell[TextData[{format, " \[LongDash] import and export .pikchr files"}], "GuideText"],
  metadata["Guide", "guide/PikchrLink"]
}];
