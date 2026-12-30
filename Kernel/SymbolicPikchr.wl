(* A symbolic representation of a core subset of the Pikchr language. *)
BeginPackage["PikchrLink`SymbolicPikchr`", {"PikchrLink`"}];

ToPikchrString::usage = "ToPikchrString[diagram] converts a symbolic Pikchr expression to Pikchr source.";
PikchrDiagram::usage = "PikchrDiagram[{statement, ...}] represents a Pikchr diagram.";
PikchrBox::usage = "PikchrBox[text, attributes...] represents a box.";
PikchrCircle::usage = "PikchrCircle[text, attributes...] represents a circle.";
PikchrEllipse::usage = "PikchrEllipse[text, attributes...] represents an ellipse.";
PikchrOval::usage = "PikchrOval[text, attributes...] represents an oval.";
PikchrCylinder::usage = "PikchrCylinder[text, attributes...] represents a cylinder.";
PikchrFile::usage = "PikchrFile[text, attributes...] represents a file symbol.";
PikchrDiamond::usage = "PikchrDiamond[text, attributes...] represents a diamond.";
PikchrDot::usage = "PikchrDot[text, attributes...] represents a dot.";
PikchrLine::usage = "PikchrLine[text, attributes...] represents a line.";
PikchrArrow::usage = "PikchrArrow[text, attributes...] represents an arrow.";
PikchrSpline::usage = "PikchrSpline[text, attributes...] represents a spline.";
PikchrArc::usage = "PikchrArc[text, attributes...] represents an arc.";
PikchrMove::usage = "PikchrMove[attributes...] represents an invisible move.";
PikchrText::usage = "PikchrText[text, attributes...] represents a text object.";
PikchrString::usage = "PikchrString[text, style...] is a label with styles such as \"Above\" or \"Bold\".";
PikchrDirection::usage = "PikchrDirection[dir] sets the layout direction to \"Up\", \"Down\", \"Left\" or \"Right\".";
PikchrLabel::usage = "PikchrLabel[name, object] names an object or position.";
PikchrAnchor::usage = "PikchrAnchor[object, edge] is a point on an object, such as its \"North\" edge.";
PikchrLast::usage = "PikchrLast[] or PikchrLast[type] refers to the previous object.";
PikchrNth::usage = "PikchrNth[n, type] refers to the n-th object of a type.";
PikchrOffset::usage = "PikchrOffset[object, {dx, dy}] is a position offset from an object or anchor.";
PikchrBetween::usage = "PikchrBetween[f, p1, p2] is the point a fraction f of the way from p1 to p2.";
PikchrRelative::usage = "PikchrRelative[distance, side, position] is a position \"Above\", \"Below\", \"LeftOf\" or \"RightOf\" another one.";
PikchrEvenWith::usage = "PikchrEvenWith[position] moves a path segment until even with a position.";
PikchrPercent::usage = "PikchrPercent[p] is a size relative to the default.";
PikchrRaw::usage = "PikchrRaw[source] inserts Pikchr source verbatim.";

Begin["`Private`"];

objectNames = <|
  PikchrBox -> "box", PikchrCircle -> "circle", PikchrEllipse -> "ellipse",
  PikchrOval -> "oval", PikchrCylinder -> "cylinder", PikchrFile -> "file",
  PikchrDiamond -> "diamond", PikchrDot -> "dot", PikchrLine -> "line",
  PikchrArrow -> "arrow", PikchrSpline -> "spline", PikchrArc -> "arc",
  PikchrMove -> "move", PikchrText -> "text"
|>;
objectHeads = Alternatives @@ Keys[objectNames];

directions = <|"Up" -> "up", "Down" -> "down", "Left" -> "left", "Right" -> "right"|>;

edges = <|
  "North" -> "n", "South" -> "s", "East" -> "e", "West" -> "w",
  "NorthEast" -> "ne", "NorthWest" -> "nw", "SouthEast" -> "se", "SouthWest" -> "sw",
  "Center" -> "c", "Start" -> "start", "End" -> "end"
|>;

textStyles = <|
  "Center" -> "center", "Left" -> "ljust", "Right" -> "rjust", "Above" -> "above",
  "Below" -> "below", "Italic" -> "italic", "Bold" -> "bold", "Monospace" -> "mono",
  "Aligned" -> "aligned", "Big" -> "big", "Small" -> "small"
|>;

sizes = <|"Width" -> "width", "Height" -> "height", "Radius" -> "radius",
  "Diameter" -> "diameter", "Thickness" -> "thickness"|>;

flags = <|"Fit" -> "fit", "Solid" -> "solid", "Thick" -> "thick", "Thin" -> "thin",
  "Invisible" -> "invisible", "Chop" -> "chop", "Close" -> "close",
  "Clockwise" -> "cw", "CounterClockwise" -> "ccw", "Then" -> "then"|>;

arrowheads = <|"Start" -> "<-", "End" -> "->", "Both" -> "<->"|>;

(* Errors are thrown and returned as a Failure by ToPikchrString. *)
error[expr_] := Throw[
  Failure["PikchrSymbolicError", <|
    "MessageTemplate" -> "Not a valid symbolic Pikchr expression: `1`",
    "MessageParameters" -> {StringTake[ToString[expr, InputForm], UpTo[80]]},
    "Expression" -> expr|>],
  $tag
];

lookup[table_, key_, context_] := Lookup[table, key, error[context]];

ToPikchrString[diagram_] := Catch[diagramString[diagram], $tag];

diagramString[PikchrDiagram[statements_List]] :=
  StringJoin[Riffle[statement /@ statements, "\n"], "\n"];
diagramString[other_] := error[other];

(* ---- statements ---- *)
statement[PikchrRaw[source_String]] := source;
statement[PikchrDirection[dir_]] := lookup[directions, dir, PikchrDirection[dir]];
statement[PikchrLabel[name_, item : (objectHeads)[___]]] := labelName[name] <> ": " <> object[item];
statement[PikchrLabel[name_, item_]] := labelName[name] <> ": " <> position[item];
statement[item : (objectHeads)[___]] := object[item];
statement[other_] := error[other];

(* Pikchr requires labels to start with an upper case letter. *)
labelName[name_String] /; StringMatchQ[name, RegularExpression["[A-Z][A-Za-z0-9_]*"]] := name;
labelName[other_] := error[other];

(* ---- objects and text ---- *)
textQ[_String | _PikchrString] := True;
textQ[list_List] := AllTrue[list, MatchQ[_String | _PikchrString]];
textQ[_] := False;

object[head_[text_?textQ, attributes___]] :=
  join[{objectNames[head], Sequence @@ (textString /@ Flatten[{text}]),
    Sequence @@ (attribute /@ {attributes})}];
object[head_[attributes___]] :=
  join[{objectNames[head], Sequence @@ (attribute /@ {attributes})}];

join[parts_] := StringRiffle[DeleteCases[parts, ""], " "];

(* Each line of a label becomes its own string. *)
quote[text_String] := StringRiffle[
  "\"" <> StringReplace[#, {"\\" -> "\\\\", "\"" -> "\\\""}] <> "\"" & /@
    StringSplit[text, "\n", All],
  " "];

textString[text_String] := quote[text];
textString[PikchrString[text_String, styles___]] :=
  join[{quote[text], Sequence @@ (lookup[textStyles, #, PikchrString[text, styles]] & /@ {styles})}];
textString[other_] := error[other];

(* ---- numbers and colors ---- *)
number[x_] /; TrueQ[Element[x, Reals]] && NumericQ[x] :=
  Module[{scaled = Round[x 10^6], whole, fraction},
    {whole, fraction} = QuotientRemainder[Abs[scaled], 10^6];
    StringJoin[
      If[scaled < 0, "-", ""], IntegerString[whole],
      If[fraction === 0, "",
        "." <> StringReplace[IntegerString[fraction, 10, 6], RegularExpression["0+$"] -> ""]]]
  ];
number[other_] := error[other];

length[PikchrPercent[p_]] := number[p] <> "%";
length[x_] := number[x];

colorString[name_String] /; StringMatchQ[name, RegularExpression["[A-Za-z]+"]] :=
  ToUpperCase[StringTake[name, 1]] <> StringDrop[name, 1];
colorString[color_?ColorQ] :=
  "0x" <> StringJoin[IntegerString[#, 16, 2] & /@
    Round[255 Clip[Take[List @@ ColorConvert[color, "RGB"], 3], {0, 1}]]];
colorString[other_] := error[other];

(* ---- attributes ---- *)
attribute[PikchrRaw[source_String]] := source;
attribute[rule : (key_String -> value_)] := Which[
  KeyExistsQ[sizes, key], sizes[key] <> " " <> length[value],
  KeyExistsQ[flags, key], flag[flags[key], value, rule],
  KeyExistsQ[directions, key], move[directions[key], value],
  True, namedAttribute[key, value]
];
attribute[other_] := error[other];

flag[word_, True, _] := word;
flag[_, False, _] := "";
flag[_, _, rule_] := error[rule];

move[word_, Automatic] := word;
move[word_, PikchrEvenWith[p_]] := word <> " until even with " <> position[p];
move[word_, distance_] := word <> " " <> length[distance];

namedAttribute["Fill", color_] := "fill " <> colorString[color];
namedAttribute["Color", color_] := "color " <> colorString[color];
namedAttribute[key : "Dashed" | "Dotted", True] := ToLowerCase[key];
namedAttribute["Dashed" | "Dotted", False] := "";
namedAttribute[key : "Dashed" | "Dotted", width_] := ToLowerCase[key] <> " " <> number[width];
namedAttribute["Arrowheads", value_] := lookup[arrowheads, value, "Arrowheads" -> value];
namedAttribute[key : "At" | "From" | "To", p_] := ToLowerCase[key] <> " " <> position[p];
namedAttribute["With", {edge_, p_}] :=
  "with ." <> lookup[edges, edge, "With" -> {edge, p}] <> " at " <> position[p];
namedAttribute["Heading", {distance_, angle_}] :=
  "go " <> length[distance] <> " heading " <> number[angle];
namedAttribute["Same", True] := "same";
namedAttribute["Same", False] := "";
namedAttribute["Same", ref_] := "same as " <> reference[ref];
namedAttribute["Behind", ref_] := "behind " <> reference[ref];
namedAttribute[key_, value_] := error[key -> value];

(* ---- references and positions ---- *)
typeName[type_] := lookup[
  AssociationThread[Capitalize[Values[objectNames]], Values[objectNames]], type, type];

reference[name_String] := labelName[name];
reference[PikchrLast[]] := "previous";
reference[PikchrLast[type_]] := "last " <> typeName[type];
reference[PikchrNth[n_Integer?Positive, type_]] :=
  ToString[n] <> ordinalSuffix[n] <> " " <> typeName[type];
reference[other_] := error[other];

ordinalSuffix[n_] := If[11 <= Mod[n, 100] <= 13, "th",
  Switch[Mod[n, 10], 1, "st", 2, "nd", 3, "rd", _, "th"]];

sides = <|"Above" -> "above", "Below" -> "below", "LeftOf" -> "left of", "RightOf" -> "right of"|>;

position[PikchrRaw[source_String]] := source;
position[{x_, y_}] /; NumericQ[x] && NumericQ[y] := number[x] <> ", " <> number[y];
(* The x coordinate of one position and the y coordinate of another. *)
position[{p_, q_}] := "(" <> position[p] <> ", " <> position[q] <> ")";
position[PikchrAnchor[ref_, edge_]] :=
  reference[ref] <> "." <> lookup[edges, edge, PikchrAnchor[ref, edge]];
(* Pikchr only allows an offset after an object or one of its anchors. *)
position[PikchrOffset[p : (_String | _PikchrLast | _PikchrNth | _PikchrAnchor), {dx_, dy_}]] :=
  position[p] <> " + (" <> number[dx] <> ", " <> number[dy] <> ")";
position[PikchrBetween[f_, p_, q_]] :=
  number[f] <> " between " <> position[p] <> " and " <> position[q];
position[PikchrRelative[distance_, side_, p_]] :=
  length[distance] <> " " <> lookup[sides, side, PikchrRelative[distance, side, p]] <> " " <> position[p];
position[ref : _String | _PikchrLast | _PikchrNth] := reference[ref];
position[other_] := error[other];

(* ---- use symbolic diagrams wherever Pikchr source is accepted ---- *)
Pikchr[diagram_PikchrDiagram, opts : OptionsPattern[]] :=
  With[{source = ToPikchrString[diagram]},
    If[FailureQ[source], source, Pikchr[source, opts]]];
PikchrSVG[diagram_PikchrDiagram, opts : OptionsPattern[]] :=
  With[{source = ToPikchrString[diagram]},
    If[FailureQ[source], source, PikchrSVG[source, opts]]];
PikchrLink`Private`exportSource[path_, diagram_PikchrDiagram, rest___] :=
  With[{source = ToPikchrString[diagram]},
    If[FailureQ[source], $Failed, PikchrLink`Private`exportSource[path, source, rest]]];

End[];
EndPackage[];
