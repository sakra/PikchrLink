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
PikchrContainer::usage = "PikchrContainer[{statement, ...}, attributes...] groups statements into one object.";
PikchrMember::usage = "PikchrMember[container, name, ...] refers to a labeled object inside a container.";
PikchrSet::usage = "PikchrSet[variable, value] assigns a Pikchr variable.";
PikchrVariable::usage = "PikchrVariable[name] is the value of a Pikchr variable.";
PikchrDistance::usage = "PikchrDistance[p1, p2] is the distance between two positions.";
PikchrX::usage = "PikchrX[object] is the x coordinate of an object or anchor.";
PikchrY::usage = "PikchrY[object] is the y coordinate of an object or anchor.";
PikchrProperty::usage = "PikchrProperty[object, property] is a property of an object, such as its \"Width\".";
PikchrDefine::usage = "PikchrDefine[name, {statement, ...}] defines a macro.";
PikchrMacro::usage = "PikchrMacro[name, argument, ...] uses a macro.";
PikchrArgument::usage = "PikchrArgument[n] is the n-th argument inside a macro definition.";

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

diagramString[PikchrDiagram[statements_List]] := lines[statements];
diagramString[other_] := error[other];
lines[statements_List] := StringJoin[Riffle[statement /@ statements, "\n"], "\n"];

(* ---- statements ---- *)
statement[PikchrRaw[source_String]] := source;
statement[PikchrDirection[dir_]] := lookup[directions, dir, PikchrDirection[dir]];
statement[PikchrLabel[name_, item : (objectHeads | PikchrContainer)[___]]] :=
  labelName[name] <> ": " <> object[item];
statement[PikchrLabel[name_, item_PikchrMacro]] := labelName[name] <> ": " <> macro[item];
statement[PikchrLabel[name_, item_]] := labelName[name] <> ": " <> position[item];
statement[item : (objectHeads | PikchrContainer)[___]] := object[item];
statement[PikchrSet[name_, value_]] := assigned[name] <> " = " <> setting[value];
statement[PikchrDefine[name_, body_List]] :=
  (* No newlines inside the braces, so that a label can precede a use of the macro. *)
  "define " <> identifier[name] <> " {" <> StringRiffle[statement /@ body, "\n"] <> "}";
statement[item_PikchrMacro] := macro[item];
statement[other_] := error[other];

(* Pikchr requires labels to start with an upper case letter. *)
labelName[name_String] /; StringMatchQ[name, RegularExpression["[A-Z][A-Za-z0-9_]*"]] := name;
labelName[other_] := error[other];

(* ---- variables and macros ---- *)
(* Expression heads that are not Wolfram arithmetic. Defined before first use in a
   definition pattern. *)
symbols = _PikchrVariable | _PikchrArgument | _PikchrDistance | _PikchrX | _PikchrY |
  _PikchrProperty;

reserved = Join[Values[objectNames], StringSplit[
  "above abs aligned and as assert at behind below between big bold bot bottom c ccw " <>
  "center chop close color cos cw dashed define diameter dist dotted down e east end " <>
  "even fill first fit from go heading height ht in int invis invisible italic last " <>
  "left ljust max min mono monospace n ne north nw of previous print rad radius right " <>
  "rjust s same se sin small solid south sqrt start sw t the then thick thickness thin " <>
  "this to top until up vertex w way west wid width with x y"]];

identifier[name_String] /; StringMatchQ[name, RegularExpression["[a-z_@$][A-Za-z0-9_]*"]] &&
  !MemberQ[reserved, name] && !StringMatchQ[name, RegularExpression["\\$[1-9]"]] := name;
identifier[other_] := error[other];

(* The default fill, color and thickness can be assigned like variables. *)
assigned[name : "fill" | "color" | "thickness"] := name;
assigned[name_] := identifier[name];

setting[value : (_String | _?ColorQ)] := colorString[value];
setting[value_] := expression[value];

macro[PikchrMacro[name_]] := identifier[name];
macro[PikchrMacro[name_, args__]] /; Length[{args}] <= 9 :=
  identifier[name] <> "(" <> StringRiffle[argument /@ {args}, ", "] <> ")";
macro[other_] := error[other];

(* Pikchr pastes an argument into the macro body as text. It splits arguments at
   commas and ends the list at the first ")", so coordinates and parentheses cannot
   be passed, and a compound expression would bind differently in the body. *)
argument[text_String] := quote[text];
argument[color_?ColorQ] := colorString[color];
argument[x : (_?realQ | symbols)] := checked[expression[x], x];
argument[x_?expressionQ] := error[x];
argument[p_] := checked[position[p], p];

checked[source_, original_] :=
  If[StringContainsQ[StringDelete[source, RegularExpression["\"(\\\\.|[^\"\\\\])*\""]], {")", ","}],
    error[original], source];

parameter[PikchrArgument[n_Integer]] /; 1 <= n <= 9 := "$" <> ToString[n];
parameter[other_] := error[other];

(* ---- objects and text ---- *)
textQ[_String | _PikchrString | _PikchrArgument] := True;
textQ[list_List] := AllTrue[list, MatchQ[_String | _PikchrString | _PikchrArgument]];
textQ[_] := False;

object[head_[text_?textQ, attributes___]] :=
  join[{objectNames[head], Sequence @@ (textString /@ Flatten[{text}]),
    Sequence @@ (attribute /@ {attributes})}];
object[head_[attributes___]] :=
  join[{objectNames[head], Sequence @@ (attribute /@ {attributes})}];
object[PikchrContainer[statements_List, text_?textQ, attributes___]] :=
  join[{"[\n" <> lines[statements] <> "]", Sequence @@ (textString /@ Flatten[{text}]),
    Sequence @@ (attribute /@ {attributes})}];
object[PikchrContainer[statements_List, attributes___]] :=
  join[{"[\n" <> lines[statements] <> "]", Sequence @@ (attribute /@ {attributes})}];
object[other_] := error[other];

join[parts_] := StringRiffle[DeleteCases[parts, ""], " "];

(* Each line of a label becomes its own string. *)
quote[text_String] := StringRiffle[
  "\"" <> StringReplace[#, {"\\" -> "\\\\", "\"" -> "\\\""}] <> "\"" & /@
    StringSplit[text, "\n", All],
  " "];

textString[text_String] := quote[text];
textString[PikchrString[text_String, styles___]] :=
  join[{quote[text], Sequence @@ (lookup[textStyles, #, PikchrString[text, styles]] & /@ {styles})}];
textString[arg_PikchrArgument] := parameter[arg];
textString[other_] := error[other];

(* ---- numbers, expressions and colors ---- *)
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
length[x_] := expression[x];

functions = <|Abs -> "abs", Min -> "min", Max -> "max", Sin -> "sin", Cos -> "cos",
  IntegerPart -> "int"|>;

realQ[x_] := NumericQ[x] && TrueQ[Element[x, Reals]];
expressionQ[x_] := realQ[x] || MatchQ[x, symbols] ||
  (MatchQ[x, (Plus | Times | Power | Abs | Min | Max | Sin | Cos | IntegerPart)[__]] &&
    AllTrue[List @@ x, expressionQ]);

expression[x_?realQ] := number[x];
expression[PikchrVariable[name_]] := identifier[name];
expression[arg_PikchrArgument] := parameter[arg];
expression[PikchrDistance[p_, q_]] := "dist(" <> position[p] <> ", " <> position[q] <> ")";
expression[PikchrX[ref_]] := position[ref] <> ".x";
expression[PikchrY[ref_]] := position[ref] <> ".y";
expression[PikchrProperty[ref_, property_]] := reference[ref] <> "." <> lookup[
  Join[sizes, <|"Fill" -> "fill", "Color" -> "color"|>], property, PikchrProperty[ref, property]];
expression[sum_Plus] := StringRiffle[operand /@ List @@ sum, " + "];
expression[Times[-1, x_]] := "-" <> operand[x];
expression[product_Times] :=
  Module[{factors = List @@ product, divisors},
    divisors = Cases[factors, Power[b_, e_?Negative] :> Power[b, -e]];
    factors = DeleteCases[factors, Power[_, _?Negative]];
    StringRiffle[If[factors === {}, {"1"}, operand /@ factors], "*"] <>
      StringJoin["/" <> operand[#] & /@ divisors]
  ];
expression[Power[b_, 1/2]] := "sqrt(" <> expression[b] <> ")";
expression[Power[b_, e_?Negative]] := "1/" <> operand[Power[b, -e]];
expression[Power[b_, n_Integer]] /; 2 <= n <= 8 :=
  StringRiffle[ConstantArray[operand[b], n], "*"];
expression[call : (head : Abs | Sin | Cos | IntegerPart)[x_]] :=
  functions[head] <> "(" <> expression[x] <> ")";
(* Pikchr's min and max take two arguments. *)
expression[(head : Min | Max)[x_, y_]] :=
  functions[head] <> "(" <> expression[x] <> ", " <> expression[y] <> ")";
expression[(head : Min | Max)[x_, rest__]] :=
  functions[head] <> "(" <> expression[x] <> ", " <> expression[head[rest]] <> ")";
expression[other_] := error[other];

(* Parenthesizes anything that could bind differently inside a larger expression. *)
operand[x_] := With[{s = expression[x]},
  If[StringMatchQ[s, RegularExpression["[A-Za-z0-9_.@$]+|[a-z]+\\([^()]*\\)"]], s, "(" <> s <> ")"]];

colorString[arg_PikchrArgument] := parameter[arg];
colorString[PikchrVariable[name_]] := identifier[name];
colorString[name_String] /; StringMatchQ[name, RegularExpression["[A-Za-z]+"]] :=
  ToUpperCase[StringTake[name, 1]] <> StringDrop[name, 1];
colorString[color_?ColorQ] :=
  "0x" <> StringJoin[IntegerString[#, 16, 2] & /@
    Round[255 Clip[Take[List @@ ColorConvert[color, "RGB"], 3], {0, 1}]]];
colorString[other_] := error[other];

(* ---- attributes ---- *)
attribute[PikchrRaw[source_String]] := source;
attribute[item_PikchrMacro] := macro[item];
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
namedAttribute[key : "Dashed" | "Dotted", width_] := ToLowerCase[key] <> " " <> expression[width];
namedAttribute["Arrowheads", value_] := lookup[arrowheads, value, "Arrowheads" -> value];
namedAttribute[key : "At" | "From" | "To", p_] := ToLowerCase[key] <> " " <> position[p];
namedAttribute["With", {edge_, p_}] :=
  "with ." <> lookup[edges, edge, "With" -> {edge, p}] <> " at " <> position[p];
namedAttribute["Heading", {distance_, angle_}] :=
  "go " <> length[distance] <> " heading " <> expression[angle];
namedAttribute["Same", True] := "same";
namedAttribute["Same", False] := "";
namedAttribute["Same", ref_] := "same as " <> reference[ref];
namedAttribute["Behind", ref_] := "behind " <> reference[ref];
namedAttribute[key_, value_] := error[key -> value];

(* ---- references and positions ---- *)
typeName["Container"] := "[]";
typeName[type_] := lookup[
  AssociationThread[Capitalize[Values[objectNames]], Values[objectNames]], type, type];

reference[name_String] := labelName[name];
reference[PikchrMember[names__]] := StringRiffle[labelName /@ {names}, "."];
reference[arg_PikchrArgument] := parameter[arg];
reference[PikchrLast[]] := "previous";
reference[PikchrLast[type_]] := "last " <> typeName[type];
reference[PikchrNth[n_Integer?Positive, type_]] :=
  ToString[n] <> ordinalSuffix[n] <> " " <> typeName[type];
reference[other_] := error[other];

ordinalSuffix[n_] := If[11 <= Mod[n, 100] <= 13, "th",
  Switch[Mod[n, 10], 1, "st", 2, "nd", 3, "rd", _, "th"]];

sides = <|"Above" -> "above", "Below" -> "below", "LeftOf" -> "left of", "RightOf" -> "right of"|>;

position[PikchrRaw[source_String]] := source;
position[{x_?expressionQ, y_?expressionQ}] := expression[x] <> ", " <> expression[y];
(* The x coordinate of one position and the y coordinate of another. *)
position[{p_, q_}] := "(" <> position[p] <> ", " <> position[q] <> ")";
position[PikchrAnchor[ref_, edge_]] :=
  reference[ref] <> "." <> lookup[edges, edge, PikchrAnchor[ref, edge]];
(* Pikchr only allows an offset after an object or one of its anchors. *)
position[PikchrOffset[p : (_String | _PikchrLast | _PikchrNth | _PikchrAnchor |
    _PikchrMember), {dx_, dy_}]] :=
  position[p] <> " + (" <> expression[dx] <> ", " <> expression[dy] <> ")";
position[PikchrBetween[f_, p_, q_]] :=
  expression[f] <> " between " <> position[p] <> " and " <> position[q];
position[PikchrRelative[distance_, side_, p_]] :=
  length[distance] <> " " <> lookup[sides, side, PikchrRelative[distance, side, p]] <> " " <> position[p];
position[ref : _String | _PikchrLast | _PikchrNth | _PikchrMember | _PikchrArgument] := reference[ref];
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
