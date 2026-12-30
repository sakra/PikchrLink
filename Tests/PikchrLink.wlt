PacletDirectoryLoad[ParentDirectory[DirectoryName[$TestFileName]]];
Needs["PikchrLink`"];

VerificationTest[
  StringStartsQ[PikchrSVG["box \"Hello\""], "<svg"],
  True, TestID -> "svg"]

VerificationTest[
  StringContainsQ[PikchrSVG["box \"Gr\[UDoubleDot]\[SZ]e \:4e16 \|01f600\""], "Gr\[UDoubleDot]\[SZ]e"],
  True, TestID -> "unicode-bmp"]

VerificationTest[
  StringContainsQ[PikchrSVG["box \"a\|01f600b\""], "a\|01f600b"],
  True, TestID -> "unicode-non-bmp"]

VerificationTest[
  PikchrSVG["box ("]["Tag"],
  "PikchrSyntaxError", TestID -> "syntax-error"]

VerificationTest[
  StringContainsQ[PikchrSVG["box", "CSSClass" -> "diagram"], "class=\"diagram\""],
  True, TestID -> "css-class"]

VerificationTest[
  PikchrSVG["box", "CSSClass" -> "a\"><script>"]["Tag"],
  "PikchrInvalidOption", TestID -> "css-class-rejected"]

VerificationTest[
  PikchrSVG["box", "DarkMode" -> True] =!= PikchrSVG["box"],
  True, TestID -> "dark-mode"]

VerificationTest[
  Head[Pikchr["arrow; box \"Hello\""]],
  Graphics, TestID -> "graphics"]

VerificationTest[
  StringContainsQ[
    PikchrSVG[File[FileNameJoin[{DirectoryName[$TestFileName], "sample.pikchr"}]]],
    "from\[NonBreakingSpace]file"],
  True, TestID -> "file-input"]

VerificationTest[
  Head[Pikchr["box \"Gr\[UDoubleDot]\[SZ]e \|01f600\""]],
  Graphics, TestID -> "graphics-unicode"]

(* The imported graphics must contain the labels, as outlines or as text. *)
labelShapes[source_] := Count[Pikchr[source], _FilledCurve | _Text | _Inset, Infinity];

VerificationTest[labelShapes["box \"Hello\""] > 0, True, TestID -> "label"]

VerificationTest[labelShapes["box \"Hello\" mono"] > 0, True, TestID -> "label-monospace"]

VerificationTest[labelShapes["box \"Hello\" bold italic"] > 0, True, TestID -> "label-bold-italic"]

(* Import / Export *)
tmp = CreateDirectory[];
file = FileNameJoin[{tmp, "d.pikchr"}];
source = "box \"Gr\[UDoubleDot]\[SZ]e\"\n";

VerificationTest[
  Export[file, source]; ByteArrayToString[ReadByteArray[file], "UTF-8"],
  source, TestID -> "export"]

VerificationTest[Head[Import[file]], Graphics, TestID -> "import-default"]

VerificationTest[Import[file, "Source"], source, TestID -> "import-source"]

VerificationTest[
  StringStartsQ[Import[file, "SVGString"], "<svg"],
  True, TestID -> "import-svg-string"]

VerificationTest[
  StringContainsQ[Import[file, {"Pikchr", "SVGString"}, "CSSClass" -> "d"], "class=\"d\""],
  True, TestID -> "import-option"]

VerificationTest[
  Export[FileNameJoin[{tmp, "g.pikchr"}], Graphics[{}]],
  $Failed, {Export::type}, TestID -> "export-graphics-rejected"]

DeleteDirectory[tmp, DeleteContents -> True];

(* Dark mode background *)
background[g_] := Lookup[Options[g], Background, None];

VerificationTest[
  background[Pikchr["box", "DarkMode" -> True]],
  GrayLevel[0.1], TestID -> "dark-background"]

VerificationTest[
  background[Pikchr["box"]],
  None, TestID -> "light-no-background"]

VerificationTest[
  background[Pikchr["box", "DarkMode" -> True, Background -> None]],
  None, TestID -> "dark-background-override"]

(* Without a notebook front end, Automatic means light. *)
VerificationTest[
  Pikchr["box", "DarkMode" -> Automatic] === Pikchr["box", "DarkMode" -> False],
  True, TestID -> "automatic-dark-mode-in-script"]

(* HTML entities in labels *)
VerificationTest[
  Head[Pikchr["box \"a&nbsp;b &rarr; c &lt; &amp; &bogus;\""]],
  Graphics, TestID -> "entities-graphics"]

VerificationTest[
  StringCases[PikchrSVG["box \"&rarr; &lt; &bogus;\""], RegularExpression["&[#\\w]+;(bogus;)?"]],
  {"&#8594;", "&lt;", "&amp;bogus;"}, TestID -> "entities-svg"]

(* Empty diagrams *)
VerificationTest[Pikchr["", "DarkMode" -> False], Graphics[{}], TestID -> "empty"]

VerificationTest[Pikchr["# nothing", "DarkMode" -> False], Graphics[{}], TestID -> "comment-only"]

(* Failures instead of $Failed or unevaluated expressions *)
VerificationTest[
  Pikchr["box \"a" <> FromCharacterCode[1] <> "b\""]["Tag"],
  "PikchrImportError", TestID -> "control-character"]

VerificationTest[
  Pikchr[File[DirectoryName[$TestFileName]]]["Tag"],
  "PikchrFileNotFound", TestID -> "directory-as-file"]

(* A paclet that cannot be written to uses a library in the user directory.
   Permissions are changed with chmod, so this does not run on Windows. *)
If[$OperatingSystem =!= "Windows",
  locked = CreateDirectory[];
  CopyDirectory[
    FileNameJoin[{ParentDirectory[DirectoryName[$TestFileName]], "CSource"}],
    FileNameJoin[{locked, "CSource"}]];
  RunProcess[{"chmod", "a-w", locked}];

  VerificationTest[
    StringStartsQ[PikchrLink`Private`libraryFile[locked], $UserBaseDirectory],
    True, TestID -> "read-only-uses-user-directory"];

  RunProcess[{"chmod", "u+w", locked}];

  VerificationTest[
    PikchrLink`Private`libraryFile[locked],
    PikchrLink`Private`bundledLibrary[locked], TestID -> "writable-uses-paclet"];

  DeleteDirectory[locked, DeleteContents -> True]
]

(* Wolfram's own arrows become Unicode arrows *)
VerificationTest[
  With[{svg = PikchrSVG["box \"\[Rule]|\[RuleDelayed]|\[TwoWayRule]|\[Implies]|\[DirectedEdge]|\[Function]\""]},
    StringContainsQ[svg, "\[RightArrow]|:\[RightArrow]|\[LeftRightArrow]|\[DoubleRightArrow]|\[RightArrow]|\[RightTeeArrow]"]],
  True, TestID -> "wolfram-arrows"]

(* A file that is not UTF-8 is read, with a warning *)
encodingDirectory = CreateDirectory[];
writeBytes[name_, bytes_] :=
  With[{path = FileNameJoin[{encodingDirectory, name}]},
    Module[{stream = OpenWrite[path, BinaryFormat -> True]},
      BinaryWrite[stream, ByteArray[bytes]]; Close[stream]];
    path];
latin1 = writeBytes["latin1.pikchr", ToCharacterCode["box \"\[ADoubleDot]\""]];

VerificationTest[
  StringStartsQ[PikchrSVG[File[latin1]], "<svg"],
  True, {Pikchr::utf8}, TestID -> "latin1-file"]

VerificationTest[
  Head[Import[latin1]],
  Graphics, {Pikchr::utf8}, TestID -> "latin1-import"]

VerificationTest[
  StringStartsQ[PikchrSVG[File[writeBytes["utf8.pikchr",
    Normal[StringToByteArray["box \"\[ADoubleDot] \|01f600\"\r\n", "UTF-8"]]]]], "<svg"],
  True, {}, TestID -> "utf8-file-no-warning"]

bom = writeBytes["bom.pikchr",
  Join[{239, 187, 191}, Normal[StringToByteArray["box \"a\"\n", "UTF-8"]]]];

VerificationTest[
  StringStartsQ[PikchrSVG[File[bom]], "<svg"],
  True, {}, TestID -> "byte-order-mark"]

VerificationTest[
  Import[bom, "Source"],
  "box \"a\"\n", TestID -> "byte-order-mark-source"]

DeleteDirectory[encodingDirectory, DeleteContents -> True];

(* "scale" changes the size of the image, without cutting off the diagram *)
extent[g_] := Differences /@ PlotRange[g];
scaled[factor_] := Pikchr["scale = " <> factor <> "\nbox; arrow; box", "DarkMode" -> False];
unscaled = Pikchr["box; arrow; box", "DarkMode" -> False];

VerificationTest[
  {extent[scaled["0.5"]], extent[scaled["2"]]},
  {extent[unscaled], extent[unscaled]},
  SameTest -> (Max[Abs[Flatten[#1 - #2]]] < 1 &), TestID -> "scale-keeps-content"]

VerificationTest[
  Table[
    First[ImageSize /. Options[scaled[f], ImageSize]] / First[Flatten[extent[unscaled]]],
    {f, {"0.5", "2"}}],
  {0.5, 2.},
  SameTest -> (Max[Abs[#1 - #2]] < 0.02 &), TestID -> "scale-sets-image-size"]

(* Dashed and dotted lines *)
dashings[source_] := Cases[Pikchr[source, "DarkMode" -> False], Dashing[d_] :> d, Infinity];

VerificationTest[
  Length[dashings[#]] & /@ {"line dashed", "arrow dotted", "box dashed", "box rad 5px dotted",
    "circle dashed fill yellow", "ellipse dashed", "cylinder dashed", "spline right then down dashed",
    "arc dashed"},
  ConstantArray[1, 9], TestID -> "dashed-shapes"]

VerificationTest[dashings["box; arrow; circle"], {}, TestID -> "solid-shapes"]

VerificationTest[
  Length[dashings["line dashed; line; line dotted; line dashed 0.2"]],
  3, TestID -> "only-dashed-lines"]

(* Dash lengths are relative to the width of the diagram. *)
VerificationTest[
  Module[{d = dashings["line dashed; line dotted"]},
    d[[1, 1]] > d[[2, 1]] && 0 < d[[2, 1]] < 0.05],
  True, TestID -> "dash-lengths"]
