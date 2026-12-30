#!/usr/bin/env wolframscript
(* Generates the documentation notebooks under Documentation/English, evaluating
   the examples with the paclet in this repository. Edit this script, not the
   notebooks, then run it again. *)
root = ParentDirectory[DirectoryName[ExpandFileName[$InputFileName]]];
PacletDirectoryLoad[root];
Needs["PikchrLink`"];
Needs["PikchrLink`SymbolicPikchr`"];

(* ---- cell helpers ---- *)
link[name_, uri_] := Cell[BoxData[ButtonBox[name, BaseStyle -> "Link",
  ButtonData -> "paclet:PikchrLink/" <> uri]], "InlineFormula"];
pikchr = link["Pikchr", "ref/Pikchr"];
pikchrSVG = link["PikchrSVG", "ref/PikchrSVG"];
format = link["\"Pikchr\"", "ref/format/Pikchr"];
code[s_String] := Cell[BoxData[s], "InlineFormula"];
codes[items_] := Riffle[code /@ items, ", "];
arg[s_String] := StyleBox[s, "TI"];

(* The layout follows that of built reference pages. *)
usage[forms_] := Cell[BoxData[GridBox[
  {"", Cell[TextData[{Cell[BoxData[RowBox[#[[1]]]], "InlineFormula"], " ", #[[2]]}]]} & /@ forms]],
  "Usage"];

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

examples[cells__] := group[{Cell["Examples", "PrimaryExamplesSection",
  WholeCellGroupOpener -> True], cells}];

guideLink = ButtonBox["PikchrLink", BaseStyle -> "Link",
  ButtonData -> "paclet:PikchrLink/guide/PikchrLink"];

seeAlso[links__] := Sequence[
  Cell["See Also", "SeeAlsoSection"],
  Cell[TextData[Riffle[{links} /. Cell[BoxData[button_], "InlineFormula"] :> button,
    "  \[FilledSmallCircle]  "]], "SeeAlso"],
  Cell["Related Guide", "MoreAboutSection"],
  Cell[TextData[{guideLink}], "MoreAbout"]];

metadata[type_, uri_, context_ : "PikchrLink`"] := Sequence @@ MapThread[
  Cell[#1, "Categorization", CellLabel -> #2, CellOpen -> False] &,
  {{type, "PikchrLink", context, "PikchrLink/" <> uri},
   {"Entity Type", "Paclet Name", "Context", "URI"}}];

(* The bar at the top of a page, linking to the guide. *)
anchorBar = Cell[BoxData[GridBox[{{Cell[TextData[{ButtonBox["PikchrLink Guide",
  BaseStyle -> "Link", ButtonData -> "paclet:PikchrLink/guide/PikchrLink"]}],
  "PacletNameCell"], ""}}]], "AnchorBarGrid"];

(* Puts the title with its usage, and the notes under "Details". *)
arrange[{title : Cell[_, "ObjectName"], rest___}] :=
  Module[{cells = {rest}, usageCells, notes, others},
    usageCells = Cases[cells, Cell[_, "Usage"]];
    notes = Cases[cells, Cell[_, "Notes"]];
    others = DeleteCases[cells, Cell[_, "Usage" | "Notes"]];
    Join[
      {anchorBar, group[Prepend[usageCells, title]]},
      If[notes === {}, {}, {group[Prepend[notes,
        Cell["Details", "NotesSection", WholeCellGroupOpener -> True]]]}],
      others]
  ];
arrange[cells_] := cells;

(* In[n]:= and Out[n]= labels, numbered through the page. *)
numberCells[cells_] :=
  Module[{n = 0},
    cells /. {
      Cell[boxes_, "Input"] :> Cell[boxes, "Input", CellLabel -> "In[" <> ToString[++n] <> "]:="],
      Cell[boxes_, "Output"] :> Cell[boxes, "Output", CellLabel -> "Out[" <> ToString[n] <> "]="]}
  ];

(* Page summaries for the search index. *)
summaries = <|
  "PikchrLink/ref/ToPikchrString" -> "ToPikchrString converts a symbolic Pikchr expression to Pikchr source.",
  "PikchrLink/ref/PikchrDiagram" -> "PikchrDiagram is the symbolic representation of a Pikchr diagram.",
  "PikchrLink/ref/Pikchr" -> "Pikchr renders Pikchr diagram source as graphics.",
  "PikchrLink/ref/PikchrSVG" -> "PikchrSVG converts Pikchr diagram source to an SVG string.",
  "PikchrLink/ref/format/Pikchr" -> "Import and export of .pikchr diagram files.",
  "PikchrLink/guide/PikchrLink" -> "Render diagrams written in the Pikchr markup language."
|>;

(* Documentation Center search takes titles and links from this metadata. *)
searchMetadata[cells_] :=
  Module[{title, categories, uri, type},
    title = First[Cases[cells, Cell[t_String, "ObjectName" | "GuideTitle"] :> t, Infinity]];
    categories = Cases[cells, Cell[c_String, "Categorization", ___] :> c, Infinity];
    type = First[categories];
    uri = Last[categories];
    {"context" -> categories[[3]], "keywords" -> {title, "PikchrLink", "Pikchr", "diagram"},
     "title" -> title, "type" -> type, "uri" -> uri, "summary" -> summaries[uri],
     "paclet" -> "PikchrLink", "label" -> "PikchrLink", "index" -> True, "language" -> "en"}
  ];

write[path_List, stylesheet_, content_List] :=
  Module[{file = FileNameJoin[{root, "Documentation", "English", Sequence @@ path}], cells, search},
    cells = numberCells[arrange[content]];
    search = searchMetadata[cells];
    If[!DirectoryQ[DirectoryName[file]],
      CreateDirectory[DirectoryName[file], CreateIntermediateDirectories -> True]];
    Put[Notebook[cells,
      Saveable -> False,
      ScreenStyleEnvironment -> "Working",
      WindowTitle -> ("title" /. search),
      TaggingRules -> {"Paclet" -> "PikchrLink", "Metadata" -> search},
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
  note["Import and export of ", code[".pikchr"], " files. An installed paclet registers the format at kernel startup, so no ", code["Needs"], " is required."],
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

(* ---- symbolic representation ---- *)
toString = link["ToPikchrString", "ref/ToPikchrString"];
diagramLink = link["PikchrDiagram", "ref/PikchrDiagram"];
symbolicContext = "PikchrLink`SymbolicPikchr`";
load = note["Load with ", code["Needs[\"PikchrLink`SymbolicPikchr`\"]"], "."];
flowchart = "diagram = PikchrDiagram[{PikchrLabel[\"A\", PikchrBox[\"Start\", \"Fit\" -> True]], PikchrArrow[], PikchrLabel[\"B\", PikchrCircle[\"End\"]], PikchrArrow[\"From\" -> PikchrAnchor[\"A\", \"South\"], \"Down\" -> 0.3, \"Then\" -> True, \"Right\" -> PikchrEvenWith[\"B\"], \"Then\" -> True, \"To\" -> PikchrAnchor[\"B\", \"South\"]]}];";

write[{"ReferencePages", "Symbols", "PikchrDiagram.nb"}, "Reference.nb", {
  Cell["PikchrDiagram", "ObjectName"],
  usage[{{{"PikchrDiagram", "[", RowBox[{"{", arg["statements"], "}"}], "]"}, "represents a Pikchr diagram symbolically."}}],
  load,
  note["It can be given to ", pikchr, ", ", pikchrSVG, ", ", code["Export"], " to a .pikchr file and ", toString, "."],
  note["Objects: ", code["PikchrBox"], ", ", code["PikchrCircle"], ", ", code["PikchrEllipse"], ", ", code["PikchrOval"], ", ", code["PikchrCylinder"], ", ", code["PikchrFile"], ", ", code["PikchrDiamond"], ", ", code["PikchrDot"], ", ", code["PikchrLine"], ", ", code["PikchrArrow"], ", ", code["PikchrSpline"], ", ", code["PikchrArc"], ", ", code["PikchrMove"], " and ", code["PikchrText"], ". The first argument is the optional label: a string, ", code["PikchrString[text, style, ...]"], " or a list of these."],
  note["Text styles: ", Sequence @@ codes[{"\"Above\"", "\"Below\"", "\"Left\"", "\"Right\"", "\"Center\"", "\"Bold\"", "\"Italic\"", "\"Monospace\"", "\"Big\"", "\"Small\"", "\"Aligned\""}], "."],
  note["Sizes: ", Sequence @@ codes[{"\"Width\"", "\"Height\"", "\"Radius\"", "\"Diameter\"", "\"Thickness\""}], ", as a number in inches or ", code["PikchrPercent[p]"], "."],
  note["Appearance: ", Sequence @@ codes[{"\"Fill\"", "\"Color\""}], " (a color or color name), ", Sequence @@ codes[{"\"Dashed\"", "\"Dotted\""}], " (True or a width), ", Sequence @@ codes[{"\"Fit\"", "\"Solid\"", "\"Thick\"", "\"Thin\"", "\"Invisible\""}], " and ", code["\"Arrowheads\""], " (\"Start\", \"End\" or \"Both\")."],
  note["Placement and paths: ", Sequence @@ codes[{"\"At\"", "\"From\"", "\"To\""}], ", ", code["\"With\" -> {edge, position}"], ", ", Sequence @@ codes[{"\"Up\"", "\"Down\"", "\"Left\"", "\"Right\""}], " (a length, Automatic or ", code["PikchrEvenWith[position]"], "), ", code["\"Heading\" -> {length, angle}"], ", ", Sequence @@ codes[{"\"Then\"", "\"Chop\"", "\"Close\"", "\"Clockwise\"", "\"CounterClockwise\"", "\"Same\"", "\"Behind\""}], ". Attributes are applied in the order given; direction attributes not separated by ", code["\"Then\""], " form one diagonal segment."],
  note["Positions: ", code["{x, y}"], ", a label, ", code["PikchrAnchor"], ", ", code["PikchrLast"], ", ", code["PikchrNth"], ", ", code["PikchrOffset"], ", ", code["PikchrBetween"], ", ", code["PikchrRelative"], " and ", code["{p, q}"], " (x of p, y of q)."],
  note["Statements also include ", code["PikchrLabel[name, object]"], " (names start with an upper case letter) and ", code["PikchrDirection"], ". ", code["PikchrRaw[source]"], " inserts Pikchr verbatim, so do not build it from untrusted text."],
  note["Containers: ", code["PikchrContainer[{statements}, attributes]"], " groups statements into one object, which draws no outline or fill of its own. Refer to labeled parts with ", code["PikchrMember[container, name]"], " and to containers with ", code["PikchrLast[\"Container\"]"], "."],
  note["Variables: ", code["PikchrSet[name, value]"], " assigns one and ", code["PikchrVariable[name]"], " uses it. Variable names start with a lower case letter and must not be Pikchr keywords such as ", code["\"w\""], "."],
  note["Numbers may be expressions using ", code["+ - * /"], ", integer powers, ", code["Sqrt, Abs, Min, Max, Sin, Cos, IntegerPart"], ", ", code["PikchrDistance"], ", ", code["PikchrX"], ", ", code["PikchrY"], " and ", code["PikchrProperty"], ". Pikchr evaluates them."],
  note["Macros: ", code["PikchrDefine[name, {statements}]"], " defines one, ", code["PikchrMacro[name, args]"], " uses it and ", code["PikchrArgument[n]"], " stands for an argument. A string argument is text; pass colors as colors. Because Pikchr pastes arguments as text, coordinates, compound expressions and anything containing parentheses cannot be passed."],
  examples[
    text["Build and render a diagram:"],
    (ToExpression[flowchart]; Cell[BoxData[flowchart], "Input"]),
    example["Pikchr[diagram]"],
    section["Scope",
      text["Use a variable, a macro and a container:"],
      example["Pikchr[PikchrDiagram[{PikchrSet[\"step\", 0.6], PikchrDefine[\"node\", {PikchrBox[PikchrArgument[1], \"Fill\" -> PikchrArgument[2], \"Fit\" -> True]}], PikchrLabel[\"C\", PikchrContainer[{PikchrMacro[\"node\", \"input\", LightBlue], PikchrArrow[\"Right\" -> PikchrVariable[\"step\"]], PikchrMacro[\"node\", \"output\", LightYellow]}]], PikchrArrow[\"From\" -> PikchrAnchor[\"C\", \"South\"], \"Down\" -> PikchrVariable[\"step\"]], PikchrCylinder[\"store\", \"Width\" -> 1.5 PikchrVariable[\"step\"]]}]]"]],
    section["Applications",
      text["Generate objects programmatically:"],
      example["Pikchr[PikchrDiagram[Riffle[Table[PikchrBox[ToString[i], \"Fit\" -> True], {i, 4}], PikchrArrow[]]]]"]]
  ],
  seeAlso[toString, pikchr],
  metadata["Symbol", "ref/PikchrDiagram", symbolicContext]
}];

write[{"ReferencePages", "Symbols", "ToPikchrString.nb"}, "Reference.nb", {
  Cell["ToPikchrString", "ObjectName"],
  usage[{{{"ToPikchrString", "[", arg["diagram"], "]"}, "converts a symbolic diagram to Pikchr source."}}],
  load,
  note["An invalid expression gives a ", code["Failure"], " with tag ", code["\"PikchrSymbolicError\""], "."],
  examples[
    text["Convert a diagram:"],
    example["ToPikchrString[PikchrDiagram[{PikchrBox[\"Hello\", \"Fill\" -> LightBlue], PikchrArrow[]}]]"],
    section["Possible Issues",
      text["Unknown attributes are reported:"],
      example["ToPikchrString[PikchrDiagram[{PikchrBox[\"Colour\" -> \"red\"]}]]"]]
  ],
  seeAlso[diagramLink, pikchr],
  metadata["Symbol", "ref/ToPikchrString", symbolicContext]
}];

(* ---- guide ---- *)
function[name_, uri_, arguments_, description_] := Cell[TextData[{
  ButtonBox[name, BaseStyle -> "Link", ButtonData -> "paclet:PikchrLink/" <> uri],
  StyleBox[arguments, "InlineCode"], "  \[Dash]  ", description}], "GuideFunction"];

webLink[label_, url_] := ButtonBox[label, BaseStyle -> "Hyperlink",
  ButtonData -> {URL[url], None}, ButtonNote -> url];
inlineWebLink[label_, url_] := webLink[label, url];
prose[parts__] := Cell[TextData[{parts}], "Text"];
heading[s_String] := Cell[s, "GuideFunctionsSection"];

SetDirectory[CreateDirectory[]];
write[{"Guides", "PikchrLink.nb"}, "Reference.nb", {
  Cell["PikchrLink", "GuideTitle"],
  Cell[TextData[{"PikchrLink renders diagrams written in ",
    inlineWebLink["Pikchr", "https://pikchr.org/"],
    ", a PIC-like markup language for diagrams in technical documentation by D. Richard Hipp. A diagram is described by a few lines of text, such as a box, an arrow and another box, and Pikchr works out where everything goes. PikchrLink turns that text into Wolfram graphics or SVG."}], "GuideAbstract"],
  prose["Load the package. Pikchr is compiled into the paclet's library, so nothing else needs to be installed. If the paclet has no library for your platform, it is compiled when first loaded, which requires a C compiler."],
  Cell[BoxData["Needs[\"PikchrLink`\"]"], "Input"],

  heading["Rendering"],
  function["Pikchr", "ref/Pikchr", "[source]", "render a source string or File[...] as Graphics"],
  function["PikchrSVG", "ref/PikchrSVG", "[source]", "convert a source string or File[...] to an SVG string"],
  prose["Objects follow each other in the current direction. Strings are labels, and attributes such as fill, dashed or fit change the appearance:"],
  example["Pikchr[\"box \\\"Source\\\" fit; arrow; box \\\"Pikchr\\\" fit fill lightblue; arrow dashed; box \\\"Graphics\\\" fit\"]"],
  prose["Dark mode follows the appearance of the notebook, and can be set with the option \"DarkMode\". Invalid source gives a Failure that shows where Pikchr stopped."],

  heading["Files"],
  function["\"Pikchr\"", "ref/format/Pikchr", "", "Import and Export of .pikchr files"],
  prose["An installed paclet registers the format when the kernel starts:"],
  example["Export[\"flow.pikchr\", \"circle \\\"start\\\"; arrow; box \\\"work\\\"\"]"],
  example["Import[\"flow.pikchr\"]"],

  heading["Symbolic diagrams"],
  function["PikchrDiagram", "ref/PikchrDiagram", "[{statements}]", "a diagram as a Wolfram expression"],
  function["ToPikchrString", "ref/ToPikchrString", "[diagram]", "convert a symbolic diagram to Pikchr source"],
  prose["Diagrams can also be built from expressions, for example generated from data. Containers, variables and macros are supported:"],
  Cell[BoxData["Needs[\"PikchrLink`SymbolicPikchr`\"]"], "Input"],
  example["Pikchr[PikchrDiagram[Riffle[Table[PikchrBox[name, \"Fit\" -> True], {name, {\"read\", \"transform\", \"write\"}}], PikchrArrow[]]]]"],

  heading["About the Pikchr language"],
  prose["The basic objects are box, circle, ellipse, oval, cylinder, file, diamond, line, arrow, spline, arc, dot, move and text. They can be named, placed relative to one another and sized with expressions and variables. The language is described on ", inlineWebLink["pikchr.org", "https://pikchr.org/"], "."],

  Cell["Related Links", "GuideRelatedLinksSection"],
  Cell[TextData[{webLink["Pikchr home page", "https://pikchr.org/"]}], "GuideRelatedLinks"],
  Cell[TextData[{webLink["Pikchr user manual", "https://pikchr.org/home/doc/trunk/doc/userman.md"]}], "GuideRelatedLinks"],
  Cell[TextData[{webLink["Pikchr examples", "https://pikchr.org/home/doc/trunk/doc/examples.md"]}], "GuideRelatedLinks"],
  metadata["Guide", "guide/PikchrLink"]
}];
DeleteFile["flow.pikchr"];
