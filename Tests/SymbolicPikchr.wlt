PacletDirectoryLoad[ParentDirectory[DirectoryName[$TestFileName]]];
Needs["PikchrLink`"];
Needs["PikchrLink`SymbolicPikchr`"];

one[statement_] := ToPikchrString[PikchrDiagram[{statement}]];
renders[diagram_] := Head[Pikchr[diagram, "DarkMode" -> False]] === Graphics;

VerificationTest[one[PikchrBox[]], "box\n", TestID -> "plain-object"]

VerificationTest[one[PikchrBox["a\nb", "Fit" -> True]], "box \"a\" \"b\" fit\n", TestID -> "text-lines"]

VerificationTest[one[PikchrBox["say \"hi\" \\ bye"]], "box \"say \\\"hi\\\" \\\\ bye\"\n", TestID -> "escaping"]

(* Text cannot break out of its string to add statements. *)
VerificationTest[
  StringContainsQ[PikchrSVG[PikchrDiagram[{PikchrBox["x\"; circle \"y"]}]], "<circle"],
  False, TestID -> "no-injection"]

VerificationTest[
  one[PikchrBox[{PikchrString["a", "Above", "Bold"], "b"}]],
  "box \"a\" above bold \"b\"\n", TestID -> "text-styles"]

VerificationTest[
  one[PikchrBox["Width" -> 1.25, "Height" -> PikchrPercent[50], "Radius" -> -1/10,
    "Fill" -> RGBColor[1, 0, 0], "Color" -> "blue", "Dashed" -> True, "Thick" -> False]],
  "box width 1.25 height 50% radius -0.1 fill 0xff0000 color Blue dashed\n",
  TestID -> "attributes"]

VerificationTest[
  one[PikchrArrow["From" -> PikchrAnchor["A", "South"], "Down" -> 0.5,
    "Right" -> PikchrEvenWith["B"], "Then" -> True, "To" -> "B", "Arrowheads" -> "Both"]],
  "arrow from A.s down 0.5 right until even with B then to B <->\n", TestID -> "path"]

VerificationTest[
  one[PikchrCircle["At" -> PikchrOffset[PikchrLast["Box"], {1, -2}]]],
  "circle at last box + (1, -2)\n", TestID -> "offset"]

VerificationTest[
  one[PikchrLabel["P", PikchrBetween[1/2, PikchrNth[2, "Box"], {"A", PikchrLast[]}]]],
  "P: 0.5 between 2nd box and (A, previous)\n", TestID -> "positions"]

(* Everything generated must be accepted by Pikchr. *)
VerificationTest[
  renders[PikchrDiagram[{
    PikchrDirection["Right"],
    PikchrLabel["A", PikchrBox["Start", "Fit" -> True, "Fill" -> "LightBlue"]],
    PikchrArrow[],
    PikchrLabel["B", PikchrCircle["End", "Color" -> Red]],
    PikchrArrow["From" -> PikchrAnchor["A", "South"], "Down" -> 0.5,
      "Right" -> PikchrEvenWith["B"], "Then" -> True, "To" -> PikchrAnchor["B", "South"]],
    PikchrLine["From" -> "A", "To" -> "B", "Chop" -> True, "Dotted" -> 0.05],
    PikchrLabel["P", PikchrBetween[0.5, "A", "B"]],
    PikchrDot["At" -> PikchrRelative[1, "Above", "P"]],
    PikchrText["note", "At" -> PikchrOffset["P", {0, -1}]],
    PikchrOval["o", "With" -> {"North", PikchrAnchor[PikchrLast["Text"], "South"]}],
    PikchrEllipse["e", "Same" -> PikchrNth[1, "Oval"]],
    PikchrCylinder["c", "Behind" -> "A"], PikchrFile["f"], PikchrDiamond["d"],
    PikchrSpline["Heading" -> {1, 45}, "Then" -> True, "Left" -> Automatic],
    PikchrArc["Clockwise" -> True], PikchrMove[],
    PikchrBox["Same" -> True, "At" -> {3, -3}, PikchrRaw["rad 5px"]],
    PikchrRaw["box \"raw\""]
  }]],
  True, TestID -> "renders"]

VerificationTest[
  renders[PikchrDiagram[{PikchrBox[], PikchrCircle["At" -> PikchrOffset[PikchrLast["Box"], {1, -2}]],
    PikchrDot["At" -> PikchrOffset[PikchrAnchor[PikchrLast[], "North"], {0, 1}]]}]],
  True, TestID -> "offset-renders"]

VerificationTest[one[PikchrBox["At" -> PikchrOffset[{1, 2}, {1, 1}]]]["Tag"],
  "PikchrSymbolicError", TestID -> "offset-needs-object"]

VerificationTest[one[PikchrBox["Colour" -> "red"]]["Tag"], "PikchrSymbolicError", TestID -> "unknown-attribute"]

VerificationTest[one[PikchrLabel["a", PikchrBox[]]]["Tag"], "PikchrSymbolicError", TestID -> "bad-label"]

VerificationTest[one[PikchrBox["Width" -> "wide"]]["Tag"], "PikchrSymbolicError", TestID -> "bad-number"]

VerificationTest[Pikchr[PikchrDiagram[{42}]]["Tag"], "PikchrSymbolicError", TestID -> "failure-from-pikchr"]

tmp = CreateDirectory[];
file = FileNameJoin[{tmp, "s.pikchr"}];

VerificationTest[
  Export[file, PikchrDiagram[{PikchrBox["x"]}]]; Import[file, "Source"],
  "box \"x\"\n", TestID -> "export"]

DeleteDirectory[tmp, DeleteContents -> True];

(* Containers *)
VerificationTest[
  one[PikchrLabel["C", PikchrContainer[{PikchrBox["a"]}, "Fill" -> Red]]],
  "C: [\nbox \"a\"\n] fill 0xff0000\n", TestID -> "container"]

VerificationTest[
  one[PikchrArrow["From" -> PikchrMember["C", "A"], "To" -> PikchrLast["Container"]]],
  "arrow from C.A to last []\n", TestID -> "container-references"]

VerificationTest[
  renders[PikchrDiagram[{
    PikchrLabel["C", PikchrContainer[{PikchrLabel["A", PikchrBox["a"]], PikchrArrow[],
      PikchrContainer[{PikchrCircle["b"]}]}]],
    PikchrArrow["From" -> PikchrAnchor[PikchrMember["C", "A"], "South"], "Down" -> 1],
    PikchrBox["At" -> PikchrOffset[PikchrLast["Container"], {0, -2}]],
    PikchrContainer[{PikchrDot[]}, "label", "At" -> {4, 0}]}]],
  True, TestID -> "container-renders"]

(* Variables and expressions *)
w = PikchrVariable["wd"];

VerificationTest[one[PikchrSet["wd", 1.5]], "wd = 1.5\n", TestID -> "set"]

VerificationTest[one[PikchrSet["fill", "lightgray"]], "fill = Lightgray\n", TestID -> "set-color"]

VerificationTest[one[PikchrBox["Width" -> 2 w]], "box width 2*wd\n", TestID -> "product"]

VerificationTest[one[PikchrBox["Width" -> (w + 1)/2]], "box width 0.5*(1 + wd)\n", TestID -> "nested"]

VerificationTest[one[PikchrBox["Width" -> 1/w]], "box width 1/wd\n", TestID -> "reciprocal"]

VerificationTest[StringContainsQ[one[PikchrBox["Width" -> Sqrt[w] + Max[w, 1, 2]]], {"sqrt(wd)", "max("}],
  True, TestID -> "functions"]

(* Pikchr computes the same value as Wolfram does. *)
boxWidth[value_] :=
  ToExpression[First[StringCases[
    PikchrSVG[PikchrDiagram[{PikchrSet["wd", 1.5], PikchrBox["Width" -> value]}]],
    "viewBox=\"0 0 " ~~ x : NumberString :> x]]];

VerificationTest[
  Table[
    Abs[boxWidth[f[w]] - boxWidth[f[1.5]]] < 0.02,
    {f, {2 # &, (# + 1)/2 &, 3/# &, # - 1 &, Sqrt[#] &, #^2 &, 1/Sqrt[#] &,
      Max[#, 1, 2] &, Min[#, 1] &, Abs[# - 4] &, 2 - #/(# + 1) &, Sin[#] + Cos[#] &}}],
  ConstantArray[True, 12], TestID -> "expressions-evaluate"]

VerificationTest[
  renders[PikchrDiagram[{PikchrLabel["A", PikchrBox[]],
    PikchrLabel["B", PikchrBox["At" -> {PikchrX["A"] + 2, PikchrY["A"] - 1}]],
    PikchrCircle["Radius" -> PikchrDistance["A", "B"]/10, "At" -> {0, -2}],
    PikchrBox["Width" -> PikchrProperty["A", "Width"]/2, "Height" -> PikchrProperty[PikchrLast[], "Radius"]]}]],
  True, TestID -> "object-expressions-render"]

VerificationTest[one[PikchrSet["box", 1]]["Tag"], "PikchrSymbolicError", TestID -> "reserved-variable"]

VerificationTest[one[PikchrBox["Width" -> Log[w]]]["Tag"], "PikchrSymbolicError", TestID -> "unknown-function"]

(* Macros *)
macros = {
  PikchrDefine["node", {PikchrBox[PikchrArgument[1], "Fill" -> PikchrArgument[2], "Width" -> PikchrArgument[3]]}],
  PikchrDefine["mark", {PikchrDot["At" -> {PikchrArgument[1], PikchrArgument[2]}]}],
  PikchrMacro["node", "a, \"b\"", RGBColor[1, 0, 0], 2],
  PikchrMacro["mark", 1, -1]};

VerificationTest[
  ToPikchrString[PikchrDiagram[macros]],
  "define node {box $1 fill $2 width $3}\ndefine mark {dot at $1, $2}\nnode(\"a, \\\"b\\\"\", 0xff0000, 2)\nmark(1, -1)\n",
  TestID -> "macro"]

VerificationTest[renders[PikchrDiagram[macros]], True, TestID -> "macro-renders"]

VerificationTest[one[PikchrMacro["m", 1, 2, 3, 4, 5, 6, 7, 8, 9, 10]]["Tag"],
  "PikchrSymbolicError", TestID -> "too-many-arguments"]

VerificationTest[one[PikchrMacro["m", {1, 1}]]["Tag"], "PikchrSymbolicError", TestID -> "coordinate-argument"]

VerificationTest[one[PikchrMacro["m", PikchrVariable["wd"] + 1]]["Tag"],
  "PikchrSymbolicError", TestID -> "compound-argument"]

VerificationTest[one[PikchrMacro["m", PikchrDistance["A", "B"]]]["Tag"],
  "PikchrSymbolicError", TestID -> "parenthesis-argument"]

VerificationTest[one[PikchrMacro["m", "f(x), y", PikchrAnchor["A", "North"], PikchrVariable["wd"]]],
  "m(\"f(x), y\", A.n, wd)\n", TestID -> "accepted-arguments"]

VerificationTest[
  renders[PikchrDiagram[{
    PikchrDefine["node", {PikchrBox[PikchrArgument[1], "Fill" -> PikchrArgument[2]]}],
    PikchrLabel["A", PikchrMacro["node", "in", LightBlue]],
    PikchrArrow["From" -> PikchrAnchor["A", "South"], "Down" -> 1]}]],
  True, TestID -> "labeled-macro-renders"]
