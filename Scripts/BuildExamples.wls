#!/usr/bin/env wolframscript
(* Generates Examples/PikchrLink.nb, storing the real outputs. Edit this script,
   not the notebook, then run it again. *)
root = ParentDirectory[DirectoryName[ExpandFileName[$InputFileName]]];
PacletDirectoryLoad[root];
Needs["PikchrLink`"];
Needs["PikchrLink`SymbolicPikchr`"];

title[s_] := Cell[s, "Title"];
section[s_] := Cell[s, "Section"];
text[s_] := Cell[s, "Text"];

(* An input cell, followed by its output unless the input ends with ";". *)
code[input_String] :=
  Module[{result = ToExpression[input, InputForm]},
    If[result === Null,
      Cell[BoxData[input], "Input"],
      Cell[CellGroupData[{Cell[BoxData[input], "Input"],
        Cell[BoxData[ToBoxes[result, StandardForm]], "Output"]}, Open]]]
  ];

(* Relative file names in the examples refer to a scratch directory. *)
temp = CreateDirectory[];
SetDirectory[temp];

cells = {
  title["PikchrLink examples"],
  text["Diagrams with the Pikchr markup language. Evaluate the next cell first; it loads the paclet from the repository that contains this notebook. A C compiler is needed if the library has not been built yet."],
  Cell[BoxData["PacletDirectoryLoad[ParentDirectory[NotebookDirectory[]]];\nNeeds[\"PikchrLink`\"];\nNeeds[\"PikchrLink`SymbolicPikchr`\"];"], "Input"],

  section["Rendering"],
  text["Pikchr renders source as graphics:"],
  code["Pikchr[\"arrow right 200% \\\"Markdown\\\" \\\"Source\\\"\nbox rad 10px \\\"Markdown\\\" \\\"Formatter\\\" fit\narrow right 200% \\\"HTML+SVG\\\" \\\"Output\\\"\"]"],
  text["Dark mode follows the notebook by default and can be chosen:"],
  code["Pikchr[\"box \\\"Hello\\\"; arrow; circle \\\"World\\\"\", \"DarkMode\" -> True]"],
  text["PikchrSVG gives the SVG source:"],
  code["svg = PikchrSVG[\"box \\\"Hello\\\"\"];"],
  code["StringTake[svg, 60]"],
  text["Errors are returned as a Failure:"],
  code["Pikchr[\"box (\"]"],

  section["Files"],
  text["The .pikchr format works with Export and Import. These cells write diagram.pikchr into a new temporary directory."],
  Cell[BoxData["SetDirectory[CreateDirectory[]];"], "Input"],
  code["Export[\"diagram.pikchr\", \"box \\\"Hello\\\"; arrow; box \\\"File\\\"\"]"],
  code["Import[\"diagram.pikchr\"]"],
  code["Import[\"diagram.pikchr\", \"Source\"]"],

  section["Symbolic diagrams"],
  text["A diagram can be built from expressions and converted to source:"],
  code["diagram = PikchrDiagram[{\n  PikchrLabel[\"A\", PikchrBox[\"Start\", \"Fit\" -> True, \"Fill\" -> LightBlue]],\n  PikchrArrow[],\n  PikchrLabel[\"B\", PikchrCircle[\"End\"]],\n  PikchrArrow[\"From\" -> PikchrAnchor[\"A\", \"South\"], \"Down\" -> 0.3, \"Then\" -> True,\n    \"Right\" -> PikchrEvenWith[\"B\"], \"Then\" -> True, \"To\" -> PikchrAnchor[\"B\", \"South\"]]\n}];"],
  code["ToPikchrString[diagram]"],
  code["Pikchr[diagram]"],
  text["Generate objects programmatically:"],
  code["Pikchr[PikchrDiagram[\n  Riffle[Table[PikchrBox[ToString[i], \"Fit\" -> True], {i, 5}], PikchrArrow[]]]]"],

  section["Wolfram process architecture"],
  text["The front end shows notebooks and sends input to the controller kernel. For parallel computations the controller kernel starts compute kernels and distributes work to them. The processes communicate through WSTP, the Wolfram Symbolic Transfer Protocol."],
  code["node[lines_, fill_, offset___] :=\n  PikchrBox[lines, \"Width\" -> 1.6, \"Height\" -> 0.6, \"Radius\" -> 0.1, \"Fill\" -> fill, offset];\nlink[from_, to_] := PikchrArrow[PikchrString[\"WSTP\", \"Above\", \"Aligned\"],\n  \"From\" -> PikchrAnchor[from, \"East\"], \"To\" -> PikchrAnchor[to, \"West\"], \"Arrowheads\" -> \"Both\"];"],
  code["architecture = PikchrDiagram[{\n  PikchrLabel[\"F\", node[{\"Front end\", \"notebooks and UI\"}, LightBlue]],\n  PikchrArrow[PikchrString[\"WSTP\", \"Above\"], \"Right\" -> 0.9, \"Arrowheads\" -> \"Both\"],\n  PikchrLabel[\"M\", node[{\"Controller kernel\", \"evaluates input\"}, LightYellow]],\n  PikchrLabel[\"K1\", node[\"Compute kernel 1\", LightGreen, \"At\" -> PikchrOffset[\"M\", {2.8, 0.9}]]],\n  PikchrLabel[\"K2\", node[\"Compute kernel 2\", LightGreen, \"At\" -> PikchrOffset[\"M\", {2.8, 0}]]],\n  PikchrLabel[\"Kn\", node[\"Compute kernel n\", LightGreen, \"At\" -> PikchrOffset[\"M\", {2.8, -0.9}]]],\n  link[\"M\", \"K1\"], link[\"M\", \"K2\"], link[\"M\", \"Kn\"],\n  PikchrText[\"\\[VerticalEllipsis]\", \"At\" -> PikchrBetween[0.5, \"K2\", \"Kn\"]],\n  PikchrText[PikchrString[\"started with LaunchKernels\", \"Italic\"],\n    \"At\" -> PikchrOffset[\"Kn\", {0, -0.55}]]\n}];"],
  code["Pikchr[architecture]"],

  section["Variables, macros and containers"],
  text["Pikchr evaluates variables and expressions. A macro reuses a definition, and a container groups objects:"],
  code["step = PikchrVariable[\"step\"];\nPikchr[PikchrDiagram[{\n  PikchrSet[\"step\", 0.6],\n  PikchrDefine[\"node\", {PikchrBox[PikchrArgument[1], \"Fill\" -> PikchrArgument[2], \"Fit\" -> True]}],\n  PikchrLabel[\"C\", PikchrContainer[{\n    PikchrMacro[\"node\", \"input\", LightBlue],\n    PikchrArrow[\"Right\" -> step],\n    PikchrMacro[\"node\", \"output\", LightYellow]}]],\n  PikchrArrow[\"From\" -> PikchrAnchor[\"C\", \"South\"], \"Down\" -> step],\n  PikchrCylinder[\"store\", \"Width\" -> 1.5 step]\n}]]"]
};

ResetDirectory[];
DeleteDirectory[temp, DeleteContents -> True];

file = FileNameJoin[{root, "Examples", "PikchrLink.nb"}];
If[!DirectoryQ[DirectoryName[file]], CreateDirectory[DirectoryName[file]]];
Put[Notebook[cells, StyleDefinitions -> "Default.nb"], file];
Print["Wrote ", file];
