BeginPackage["PikchrLink`"];

Pikchr::usage = "Pikchr[source] renders Pikchr source (a string or File[...]) as graphics.";
Pikchr::build = "The PikchrLink library could not be compiled or loaded. Check that a C compiler is installed; see CCompilers[] in the CCompilerDriver package.`1`";
Pikchr::utf8 = "File `1` is not valid UTF-8. Its bytes are read as single-byte characters.";
Pikchr::stale = "The C sources are newer than the library, which could not be rebuilt. The old library `1` is used.";
PikchrSVG::usage = "PikchrSVG[source] converts Pikchr source (a string or File[...]) to an SVG string.";

Begin["`Private`"];

$root = DirectoryName[$InputFileName, 2];
Get[FileNameJoin[{$root, "Kernel", "Build.wl"}]];
Needs["PikchrLink`Formats`"];

(* Compile for this platform on loading, if needed. *)
If[libraryOutdatedQ[$root],
  If[buildLibrary[$root] === $Failed,
    Message[Pikchr::build, buildHint[]];
    If[FileExistsQ[libraryFile[$root]], Message[Pikchr::stale, libraryFile[$root]]]
  ]
];

Options[PikchrSVG] = {"DarkMode" -> False, "CSSClass" -> None};
Options[Pikchr] = {"DarkMode" -> Automatic, "CSSClass" -> None, Background -> Automatic};

(* The appearance the front end shows for a notebook: its own LightDark setting or
   the Preferences one, with "System setting" already resolved. *)
darkNotebookQ[notebook_] := AbsoluteCurrentValue[notebook, LightDark] === "Dark";

(* Without a notebook front end, such as in scripts, Automatic means light. *)
resolveDark[Automatic] := TrueQ[$Notebooks] && darkNotebookQ[EvaluationNotebook[]];
resolveDark[value_] := value;

(* Returns the library function, or $Failed without messages. *)
loadRender[library_] :=
  If[!FileExistsQ[library], $Failed,
    Replace[
      Quiet[LibraryFunctionLoad[library, "pikchrRender",
        {"UTF8String", "UTF8String", Integer}, "DataStore"]],
      Except[_LibraryFunction] -> $Failed
    ]
  ];

(* An existing library may not load, for example one built by a newer Wolfram
   version. It is then compiled again for this version, outside the paclet. *)
loadOrRebuild[] :=
  Module[{function, library},
    function = loadRender[libraryFile[$root]];
    If[function =!= $Failed, Return[function]];
    library = versionLibrary[$root];
    function = loadRender[library];
    If[function =!= $Failed, Return[function]];
    If[buildLibrary[$root, library] =!= $Failed, function = loadRender[library]];
    If[function === $Failed, Message[Pikchr::build, buildHint[]]];
    function
  ];

render := render = loadOrRebuild[];

fail[tag_, message_] := Failure[tag, <|"MessageTemplate" -> "`1`", "MessageParameters" -> {message}|>];

(* Pikchr copies HTML entities such as &nbsp; from labels into the SVG, but XML
   only defines five of them. The others become numeric character references, and
   unknown names are shown literally. *)
xmlEntity[entity : "&amp;" | "&lt;" | "&gt;" | "&quot;" | "&apos;"] := entity;
xmlEntity[entity_] :=
  Module[{text},
    text = First[Cases[
      ImportString["<html><body><p>x" <> entity <> "x</p></body></html>", {"HTML", "XMLObject"}],
      XMLElement["p", _, {content_String}] :> StringTake[content, {2, -2}],
      Infinity], entity];
    If[text === entity,
      "&amp;" <> StringDrop[entity, 1],
      StringJoin["&#" <> ToString[#] <> ";" & /@ ToCharacterCode[text]]]
  ];
fixEntities[svg_] := StringReplace[svg,
  entity : RegularExpression["&[A-Za-z][A-Za-z0-9]*;"] :> xmlEntity[entity]];

(* Decodes a file's bytes. ByteArrayToString falls back to single-byte characters
   for invalid UTF-8, which is reported with the file's name instead. *)
decode[bytes_, path_] :=
  Module[{text},
    If[bytes === EndOfFile, Return[""]];
    text = Quiet[ByteArrayToString[bytes, "UTF-8"], $CharacterEncoding::utf8];
    If[StringToByteArray[text, "UTF-8"] =!= bytes, Message[Pikchr::utf8, path]];
    (* Some Windows editors start UTF-8 files with a byte order mark, which
       Pikchr does not accept. *)
    StringDelete[text, StartOfString ~~ FromCharacterCode[65279]]
  ];

PikchrSVG[File[path_String], opts : OptionsPattern[]] :=
  Module[{bytes},
    If[FileType[path] =!= File, Return[fail["PikchrFileNotFound", "File not found: " <> path]]];
    bytes = ReadByteArray[path];
    If[!ByteArrayQ[bytes] && bytes =!= EndOfFile,
      Return[fail["PikchrFileError", "File could not be read: " <> path]]];
    PikchrSVG[decode[bytes, path], opts]
  ];

(* Wolfram has arrows of its own in the private use area, which fonts do not
   have. They are replaced by the Unicode arrows that look like them, which Pikchr
   also accepts as arrowheads. *)
arrows = {"\[Rule]" -> "\[RightArrow]", "\[RuleDelayed]" -> ":\[RightArrow]",
  "\[TwoWayRule]" -> "\[LeftRightArrow]", "\[Implies]" -> "\[DoubleRightArrow]",
  "\[DirectedEdge]" -> "\[RightArrow]", "\[Function]" -> "\[RightTeeArrow]"};

PikchrSVG[source_String, OptionsPattern[]] :=
  Module[{class, dark, result},
    class = Replace[OptionValue["CSSClass"], None -> ""];
    dark = resolveDark[OptionValue["DarkMode"]];
    (* The class name is inserted verbatim into the SVG, so restrict it. *)
    If[!StringQ[class] || !StringMatchQ[class, RegularExpression["[A-Za-z0-9_ -]*"]],
      Return[fail["PikchrInvalidOption", "Invalid \"CSSClass\" value."]]];
    If[!BooleanQ[dark],
      Return[fail["PikchrInvalidOption", "\"DarkMode\" must be True, False or Automatic."]]];
    (* A NUL character would silently truncate the C string. *)
    If[StringContainsQ[source, FromCharacterCode[0]],
      Return[fail["PikchrInvalidSource", "Source contains a NUL character."]]];
    If[!FileExistsQ[libraryFile[$root]],
      Return[fail["PikchrLibraryError", "The PikchrLink library is not built."]]];
    result = render[StringReplace[source, arrows], class, Boole[dark]];
    Replace[result, {
      Developer`DataStore[w_Integer, _, message_String] /; w < 0 :>
        (* The caret in the message only lines up in a monospaced font. *)
        Failure["PikchrSyntaxError", <|"MessageTemplate" -> "`1`",
          "MessageParameters" -> {message},
          "Message" -> Style[message, FontFamily -> "Source Code Pro"]|>],
      Developer`DataStore[_, _, svg_String] :> fixEntities[svg],
      _ :> fail["PikchrLibraryError", "The Pikchr library call failed."]
    }]
  ];

(* The SVG import on Linux drops text unless it names an installed font, and
   Pikchr names none. Ask fontconfig, which also covers other font setups. *)
fontFamily[pattern_] :=
  Replace[Quiet[RunProcess[{"fc-match", "-f", "%{family}", pattern}]], {
    KeyValuePattern[{"ExitCode" -> 0, "StandardOutput" -> families_String}] :>
      First[StringCases[families, StartOfString ~~ RegularExpression["[A-Za-z0-9 _-]+"]], None],
    _ -> None
  }];

(* DejaVu has a separate file for each style. The import can lose bold with a
   variable font, so the system default is only used without DejaVu. fc-match
   answers with another family if the one asked for is not installed. *)
installedFont[preferred_, generic_] :=
  If[fontFamily[preferred] === preferred, preferred,
    Replace[fontFamily[generic], None -> preferred]];

serifFont := serifFont = installedFont["DejaVu Serif", "serif"];
monospaceFont := monospaceFont = installedFont["DejaVu Sans Mono", "monospace"];

nameFonts[svg_] := StringReplace[svg,
  element : RegularExpression["<text [^>]*>"] :>
    If[StringContainsQ[element, "font-family=\"monospace\""],
      StringReplace[element, "font-family=\"monospace\"" -> "font-family=\"" <> monospaceFont <> "\""],
      StringReplace[element, StartOfString ~~ "<text " -> "<text font-family=\"" <> serifFont <> "\" "]
    ]];

(* Windows and macOS import the SVG as it is. *)
importableSVG[svg_] := If[$OperatingSystem === "Unix", nameFonts[svg], svg];

(* With "scale" set, Pikchr adds a width and height that differ from the viewBox.
   The SVG import takes them as the drawing area without scaling the content,
   which cuts it off. So import without them, and apply them as the image size. *)
sizeAttributes = RegularExpression[" width=\"([0-9.]+)\" height=\"([0-9.]+)\""];

(* The regular expressions below only capture digits and dots, so evaluating
   what they capture is safe. *)
decimal[s_String] := ToExpression[s];

(* The SVG import ignores stroke-dasharray. It does keep stroke widths, so each
   dash pattern gets a width of its own, differing by less than can be seen, and
   the dashing is added to the shapes that have that width. *)
dashedStroke = RegularExpression[
  "stroke-width:([0-9.]+);([^\"]*?stroke-dasharray:([0-9.,]+);)"];

(* Returns the marked SVG and a list of {marked width, dash lengths}. *)
markDashes[svg_] :=
  Module[{patterns, widths},
    patterns = DeleteDuplicates[StringCases[svg, dashedStroke :> {"$1", "$3"}]];
    widths = Association @ MapIndexed[
      #1 -> decimal[First[#1]] (1 + First[#2]/10000.) &, patterns];
    {StringReplace[svg, dashedStroke :>
       "stroke-width:" <> ToString[CForm[widths[{"$1", "$3"}]]] <> ";$2"],
     {widths[#], decimal /@ StringSplit[Last[#], ","]} & /@ patterns}
  ];

(* Widths and lengths in the graphics are fractions of the viewBox width. *)
restoreDashes[graphics_, {}, _] := graphics;
restoreDashes[graphics_, dashes_, width_] :=
  graphics /. style : Style[primitives_, directives__] :>
    With[{found = Cases[{directives}, Thickness[t_] :> t width, {1, 2}]},
      With[{dash = SelectFirst[dashes, Function[d, AnyTrue[found, Abs[# - First[d]] < 0.00002 &]]]},
        (* Arrowheads and labels carry a width too, but have no outline. *)
        If[MissingQ[dash] || (FreeQ[primitives, JoinedCurve] && FreeQ[{directives}, EdgeForm]), style,
          If[FreeQ[{directives}, EdgeForm],
            Style[primitives, directives, Dashing[Last[dash]/width]],
            Style[primitives, directives, EdgeForm[Dashing[Last[dash]/width]]]
          ]
        ]
      ]
    ];

importSVGGraphics[svg_] :=
  Module[{tag, size, marked, dashes, viewWidth, graphics},
    tag = First[StringCases[svg, StartOfString ~~ Shortest["<svg" ~~ ___ ~~ ">"]], ""];
    size = StringCases[tag, sizeAttributes :> {FromDigits["$1"], FromDigits["$2"]}];
    {marked, dashes} = markDashes[svg];
    viewWidth = First[StringCases[tag, "viewBox=\"0 0 " ~~ w : NumberString :>
      decimal[w]], 1];
    graphics = Quiet[ImportByteArray[StringToByteArray[
      StringReplace[importableSVG[marked], sizeAttributes -> "", 1], "UTF-8"], {"SVG", "Graphics"}]];
    If[Head[graphics] === Graphics, graphics = restoreDashes[graphics, dashes, viewWidth]];
    If[size === {} || Head[graphics] =!= Graphics, graphics,
      Show[graphics, ImageSize -> First[size]]]
  ];

Pikchr[source : _String | _File, opts : OptionsPattern[]] :=
  Module[{dark, svg, graphics, background},
    dark = resolveDark[OptionValue["DarkMode"]];
    svg = PikchrSVG[source, "DarkMode" -> dark, "CSSClass" -> OptionValue["CSSClass"]];
    If[FailureQ[svg], Return[svg]];
    graphics = If[StringStartsQ[svg, "<!-- empty pikchr diagram -->"],
      Graphics[{}],
      (* ImportString fails on non-ASCII text, so import the UTF-8 bytes. *)
      importSVGGraphics[svg]
    ];
    If[Head[graphics] =!= Graphics,
      Return[fail["PikchrImportError",
        "Wolfram could not import the SVG. Check the labels for control characters."]]];
    (* The SVG is transparent, so the light lines of dark mode need a dark
       background to be visible. *)
    background = Replace[OptionValue[Background],
      Automatic :> If[dark, GrayLevel[0.1], None]];
    If[background === None, graphics, Show[graphics, Background -> background]]
  ];

(* Import and Export of .pikchr files; registered in Formats.wl. *)
readSource[path_] := decode[ReadByteArray[path], path];

importSource[path_, ___] := {"Source" -> readSource[path]};
importSVG[path_, opts___] :=
  {"SVGString" -> PikchrSVG[readSource[path], FilterRules[{opts}, Options[PikchrSVG]]]};
importGraphics[path_, opts___] :=
  {"Graphics" -> Pikchr[readSource[path], FilterRules[{opts}, Options[Pikchr]]]};

(* Only Pikchr source can be exported; graphics cannot be turned into Pikchr. *)
exportSource[path_, source_String, ___] :=
  Module[{stream = OpenWrite[path, BinaryFormat -> True]},
    BinaryWrite[stream, StringToByteArray[source, "UTF-8"]];
    Close[stream]
  ];
exportSource[_, data_, ___] := (Message[Export::type, Head[data], "Pikchr"]; $Failed);

End[];
EndPackage[];
