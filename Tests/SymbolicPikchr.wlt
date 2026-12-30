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
