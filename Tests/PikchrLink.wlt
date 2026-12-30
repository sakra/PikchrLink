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
