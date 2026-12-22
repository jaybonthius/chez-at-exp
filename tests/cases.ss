(code #\@ "@foo"
  (foo))
(code #\@ "@foo{}"
  ((foo)))
(code #\@ "@foo[]"
  ((foo)))
(code #\@ "@foo[]{}"
  ((foo)))
(code #\@ "foo@"
  (foo@))
(code #\@ "fo@o"
  (fo@o))
(code #\@ "\\@foo"
  (@foo))
(code #\@ "|@foo|"
  (@foo))
(code #\@ "@foo@bar"
  (foo@bar))
(code #\@ "@foo@bar."
  (foo@bar.))
(code #\@ "@foo@bar:"
  (foo@bar:))
(code #\@ "@foo@bar;"
  (foo@bar))
(code #\@ "@foo[]@bar{}"
  ((foo) (bar)))
(code #\@ "@foo{foo@|bar|.}"
  ((foo "foo" bar ".")))
(code #\@ "@foo{foo@bar;}"
  ((foo "foo" bar ";")))
(code #\@ "(define |@foo| '\\@bar@baz)"
  ((define @foo (quote @bar@baz))))
(code #\@ "@foo{foo@2.}"
  ((foo "foo" 2.0)))
(code #\@ "@foo{bar}"
  ((foo "bar")))
(code #\@ "@foo[]{bar}"
  ((foo "bar")))
(code #\@ "@foo[bar]"
  ((foo bar)))
(code #\@ "@foo[bar]{}"
  ((foo bar)))
(code #\@ "@foo[bar][baz]"
  ((foo bar) (baz)))
(code #\@ "@foo[bar]{baz}"
  ((foo bar "baz")))
(code #\@ "@foo[bar]{baz}[blah]"
  ((foo bar "baz") (blah)))
(code #\@ "@foo[bar]{baz}@foo[blah]"
  ((foo bar "baz") (foo blah)))
(code #\@ "@foo[#:x y]{bar}"
  ((foo (keyword "x") y "bar")))
(code #\@ "@foo[1 (* 2 3)]{bar}"
  ((foo 1 (* 2 3) "bar")))
(code #\@ "@foo[@bar{...}]{blah}"
  ((foo (bar "...") "blah")))
(code #\@ "@{}"
  (()))
(code #\@ "@[]"
  (()))
(code #\@ "@{foo}"
  (("foo")))
(code #\@ "@[foo]"
  ((foo)))
(code #\@ "@{@foo bar}"
  ((foo " bar")))
(code #\@ "@|{blah}|"
  (("blah")))
(code #\@ "@|{blah|@foo bleh}|"
  (("blah" foo " bleh")))
(code #\@ "@|{|@meh blah|@foo bleh}|"
  ((meh " blah" foo " bleh")))
(code #\@ "@foo{bar baz}"
  ((foo "bar baz")))
(code #\@ "@foo{bar  baz}"
  ((foo "bar  baz")))
(code #\@ "@foo{ bar }"
  ((foo " bar ")))
(code #\@ "@foo{  bar   }"
  ((foo "  bar   ")))
(code #\@ "@foo{ }"
  ((foo " ")))
(code #\@ "@foo{  }"
  ((foo "  ")))
(code #\@ "@foo[1]{bar baz}"
  ((foo 1 "bar baz")))
(code #\@ "@foo[1]{bar  baz}"
  ((foo 1 "bar  baz")))
(code #\@ "@foo[1]{ bar }"
  ((foo 1 " bar ")))
(code #\@ "@foo[1]{  bar   }"
  ((foo 1 "  bar   ")))
(code #\@ "@foo[1]{ }"
  ((foo 1 " ")))
(code #\@ "@foo[1]{  }"
  ((foo 1 "  ")))
(code #\@ "@foo{bar baz\n     blah}"
  ((foo "bar baz" "\n" "blah")))
(code #\@ "@foo[1]{bar baz\n        blah}"
  ((foo 1 "bar baz" "\n" "blah")))
(code #\@ "@foo{bar baz\n\n     blah}"
  ((foo "bar baz" "\n" "\n" "blah")))
(code #\@ "@foo{bar baz\n\n\n     blah}"
  ((foo "bar baz" "\n" "\n" "\n" "blah")))
(code #\@ "@foo{bar\n     }"
  ((foo "bar")))
(code #\@ "@foo{\n     bar}"
  ((foo "bar")))
(code #\@ "@foo{\n     bar\n     }"
  ((foo "bar")))
(code #\@ "@foo{\n\n     bar\n     }"
  ((foo "\n" "bar")))
(code #\@ "@foo{\n     bar\n\n     }"
  ((foo "bar" "\n")))
(code #\@ "@foo{\n\n     bar\n\n     }"
  ((foo "\n" "bar" "\n")))
(code #\@ "@foo{\n     }"
  ((foo "\n")))
(code #\@ "@foo{\n\n     }"
  ((foo "\n" "\n")))
(code #\@ "@foo{\n\n\n     }"
  ((foo "\n" "\n" "\n")))
(code #\@ "@foo{@bar}"
  ((foo bar)))
(code #\@ "@foo{@bar{}}"
  ((foo (bar))))
(code #\@ "@foo{111@bar{222}333}"
  ((foo "111" (bar "222") "333")))
(code #\@ "@foo{111@bar[222]333}"
  ((foo "111" (bar 222) "333")))
(code #\@ "@foo[111 @bar{222} 333]"
  ((foo 111 (bar "222") 333)))
(code #\@ "@foo[111 @bar{222}333]"
  ((foo 111 (bar "222") 333)))
(code #\@ "@foo[111 @bar[222]333]"
  ((foo 111 (bar 222) 333)))
(code #\@ "@foo[111 @bar 222]"
  ((foo 111 bar 222)))
(code #\@ "@foo{111 @bar 222}"
  ((foo "111 " bar " 222")))
(code #\@ "@foo{@bar 111}"
  ((foo bar " 111")))
(code #\@ "@foo{111 @bar}"
  ((foo "111 " bar)))
(code #\@ "@foo{ @bar }"
  ((foo " " bar " ")))
(code #\@ "@foo{bar @baz[3]\n     blah}"
  ((foo "bar " (baz 3) "\n" "blah")))
(code #\@ "@foo{bar @baz{3}\n     blah}"
  ((foo "bar " (baz "3") "\n" "blah")))
(code #\@ "@foo{bar @baz[2 3]{4 5}\n     blah}"
  ((foo "bar " (baz 2 3 "4 5") "\n" "blah")))
(code #\@ "@foo{bar @baz[2 3] {4 5}}"
  ((foo "bar " (baz 2 3) " {4 5}")))
(code #\@ "@foo [bar]"
  (foo (bar)))
(code #\@ "@foo {bar}"
  (foo (bar)))
(code #\@ "@foo[bar] {baz}"
  ((foo bar) (baz)))
(code #\@ "@foo{bar @baz {bleh}}"
  ((foo "bar " baz " {bleh}")))
(code #\@ "@foo{1 @(+ 2 3) 4}"
  ((foo "1 " (+ 2 3) " 4")))
(code #\@ "@(lambda (x) x){blah}"
  (((lambda (x) x) "blah")))
(code #\@ "@(lambda (x) x)[blah]"
  (((lambda (x) x) blah)))
(code #\@ "@foo{bar}{baz}"
  ((foo "bar") (baz)))
(code #\@ "@@foo{bar}{baz}"
  (((foo "bar") "baz")))
(code #\@ "@@foo{bar} {baz}"
  ((foo "bar") (baz)))
(code #\@ "@@foo{bar}{baz}{}"
  (((foo "bar") "baz") ()))
(code #\@ "@@@foo{bar}{baz}{}"
  ((((foo "bar") "baz"))))
(code #\@ "@@@foo[]{}[][]"
  ((((foo)))))
(code #\@ "@@@foo[]{}[][][]"
  ((((foo))) ()))
(code #\@ "@foo{foo@|3|.}"
  ((foo "foo" 3 ".")))
(code #\@ "@foo{foo@|(f 1)|{bar}}"
  ((foo "foo" (f 1) "{bar}")))
(code #\@ "@foo{foo@|bar|[1]{baz}}"
  ((foo "foo" bar "[1]{baz}")))
(code #\@ "@'foo"
  ((quote foo)))
(code #\@ "@'foo[1 2]"
  ((quote (foo 1 2))))
(code #\@ "@'foo{bar}"
  ((quote (foo "bar"))))
(code #\@ "@`foo{bar}"
  ((quasiquote (foo "bar"))))
(code #\@ "@,foo{bar}"
  ((unquote (foo "bar"))))
(code #\@ "@,@foo{bar}"
  ((unquote-splicing (foo "bar"))))
(code #\@ "@`',foo{bar}"
  ((quasiquote (quote (unquote (foo "bar"))))))
(code #\@ "@`',`',foo{bar}"
  ((quasiquote (quote (unquote (quasiquote (quote (unquote (foo "bar")))))))))
(code #\@ "@``'',,foo{bar}"
  ((quasiquote (quasiquote (quote (quote (unquote (unquote (foo "bar")))))))))
(code #\@ "@`',@foo{bar}"
  ((quasiquote (quote (unquote-splicing (foo "bar"))))))
(code #\@ "@`',@`',@foo{bar}"
  ((quasiquote (quote (unquote-splicing (quasiquote (quote (unquote-splicing (foo "bar")))))))))
(code #\@ "@``'',@,@foo{bar}"
  ((quasiquote (quasiquote (quote (quote (unquote-splicing (unquote-splicing (foo "bar")))))))))
(code #\@ "@``'',,,@,@foo{bar}"
  ((quasiquote (quasiquote (quote (quote (unquote (unquote (unquote-splicing (unquote-splicing (foo "bar")))))))))))
(code #\@ "@#'foo{bar}"
  ((syntax (foo "bar"))))
(code #\@ "@#`foo{bar}"
  ((quasisyntax (foo "bar"))))
(code #\@ "@#,foo{bar}"
  ((unsyntax (foo "bar"))))
(code #\@ "@#''foo{bar}"
  ((syntax (quote (foo "bar")))))
(code #\@ "@#`'#,foo{bar}"
  ((quasisyntax (quote (unsyntax (foo "bar"))))))
(code #\@ "@`foo{123 @,bar{456} 789}"
  ((quasiquote (foo "123 " (unquote (bar "456")) " 789"))))
(code #\@ "@`(unquote foo){blah}"
  ((quasiquote ((unquote foo) "blah"))))
(code #\@ "@foo{f{o}o}"
  ((foo "f{o}o")))
(code #\@ "@foo{{{}}{}}"
  ((foo "{{}}{}")))
(code #\@ "@foo{f[o]o}"
  ((foo "f[o]o")))
(code #\@ "@foo{[{}]{}}"
  ((foo "[{}]{}")))
(code #\@ "@foo{x@\"y\"z}"
  ((foo "xyz")))
(code #\@ "@foo{A @\"}\" marks the end}"
  ((foo "A } marks the end")))
(code #\@ "@foo{The prefix is: @\"@\".}"
  ((foo "The prefix is: @.")))
(code #\@ "@foo{@\"@x{y}\" => (x \"y\")}"
  ((foo "@x{y} => (x \"y\")")))
(code #\@ "@foo|{...}|"
  ((foo "...")))
(code #\@ "@foo|{\"}\" after \"{\"}|"
  ((foo "\"}\" after \"{\"")))
(code #\@ "@foo|{Nesting |{is}| ok}|"
  ((foo "Nesting |{is}| ok")))
(code #\@ "@foo|{Nested @form{not}}|"
  ((foo "Nested @form{not}")))
(code #\@ "@foo|{Nested |@form|{yes}|}|"
  ((foo "Nested " (form "yes"))))
(code #\@ "@foo|{Nested |@form{indep@{end}ence}}|"
  ((foo "Nested " (form "indep" ("end") "ence"))))
(code #\@ "@foo|{Nested |@|name|}|"
  ((foo "Nested " name)))
(code #\@ "@foo|{With\n      |@bar{multiple}\n      lines.}|"
  ((foo "With" "\n" (bar "multiple") "\n" "lines.")))
(code #\@ "@t|{In |@i|{sub|@\"@\"s}| too}|"
  ((t "In " (i "sub@s") " too")))
(code #\@ "@foo|<<<{@x{foo} |@{bar}|.}>>>|"
  ((foo "@x{foo} |@{bar}|.")))
(code #\@ "@foo|<<<{@x{foo} |<<<@{bar}|.}>>>|"
  ((foo "@x{foo} " ("bar") "|.")))
(code #\@ "@foo|!!{X |!!@b{Y}...}!!|"
  ((foo "X " (b "Y") "...")))
(code #\@ "(1 2 @; comment\n 3 4)"
  ((1 2 3 4)))
(code #\@ "@foo{bar @; comment\n     baz@;\n     blah}"
  ((foo "bar bazblah")))
(code #\@ "@foo{bar @; comment, with space and newline\n\n     baz}"
  ((foo "bar " "\n" "baz")))
(code #\@ "hello @; comment at eof"
  (hello))
(code #\@ "@foo{bar @;{a balanced comment} baz}"
  ((foo "bar  baz")))
(code #\@ "@foo|{bar @;{a non-comment} baz}|"
  ((foo "bar @;{a non-comment} baz")))
(code #\@ "@foo|{bar |@;{a balanced comment again} baz}|"
  ((foo "bar  baz")))
(code #\@ "@foo{First line@;{there is still a\n                  newline here;}\n     Second line}"
  ((foo "First line" "\n" "Second line")))
(code #\@ "@foo{A long @;\n     single-@;\n     string arg.}"
  ((foo "A long single-string arg.")))
(code #\@ "@foo{ bar\n     baz }"
  ((foo " bar" "\n" "baz ")))
(code #\@ "@foo{bar\n}"
  ((foo "bar")))
(code #\@ "@foo{\nbar}"
  ((foo "bar")))
(code #\@ "@foo{\n  bar\n}"
  ((foo "bar")))
(code #\@ "@foo{\n\n  bar\n\n}"
  ((foo "\n" "bar" "\n")))
(code #\@ "@foo{\n  bar\n\n  baz\n}"
  ((foo "bar" "\n" "\n" "baz")))
(code #\@ "@foo{\n}"
  ((foo "\n")))
(code #\@ "@foo{\n  bar\n  baz\n  blah\n}"
  ((foo "bar" "\n" "baz" "\n" "blah")))
(code #\@ "@foo{\n  begin\n    x++;\n  end}"
  ((foo "begin" "\n" "  " "x++;" "\n" "end")))
(code #\@ "@foo{\n    a\n   b\n  c}"
  ((foo "  " "a" "\n" " " "b" "\n" "c")))
(code #\@ "@foo{bar\n       baz\n     bbb}"
  ((foo "bar" "\n" "  " "baz" "\n" "bbb")))
(code #\@ "@foo{ bar\n        baz\n      bbb}"
  ((foo " bar" "\n" "   " "baz" "\n" " " "bbb")))
(code #\@ "@foo{bar\n   baz\n   bbb}"
  ((foo "bar" "\n" "baz" "\n" "bbb")))
(code #\@ "@foo{ bar\n   baz\n   bbb}"
  ((foo " bar" "\n" "baz" "\n" "bbb")))
(code #\@ "@foo{ bar\n   baz\n     bbb}"
  ((foo " bar" "\n" "baz" "\n" "  " "bbb")))
(code #\@ "@text{Some @b{bold\n  text}, and\n  more text.}"
  ((text "Some " (b "bold" "\n" "text") ", and" "\n" "more text.")))
(code #\@ "@code{\n  begin\n    i = 1, r = 1\n    @bold{while i < n do\n            r *= i++\n          done}\n  end\n}"
  ((code "begin" "\n" "  " "i = 1, r = 1" "\n" "  " (bold "while i < n do" "\n" "  " "r *= i++" "\n" "done") "\n" "end")))
(code #\@ "@foo{x1\n     x2@;\n              y2\n     x3@;{\n              ;}y3\n     x4@|\n              |y4\n     x5}"
  ((foo "x1" "\n" "x2y2" "\n" "x3y3" "\n" "x4" "y4" "\n" "x5")))
(code #\@ "@foo{x@||z}"
  ((foo "x" "z")))
(code #\@ "@foo{x@|\"y\"|z}"
  ((foo "x" "y" "z")))
(code #\@ "@foo{x@|\"y\" \"z\"|}"
  ((foo "x" "y" "z")))
(code #\@ "@foo{x@|1 (+ 2 3) 4|y}"
  ((foo "x" 1 (+ 2 3) 4 "y")))
(code #\@ "@foo{x@|*\n        *|y}"
  ((foo "x" * * "y")))
(code #\@ "@foo{Alice@||Bob@|\n     |Carol}"
  ((foo "Alice" "Bob" "Carol")))
(code #\@ "@foo{Alice@||Bob@| x\n     |Carol}"
  ((foo "Alice" "Bob" x "Carol")))
(code #\@ "@foo{@||\n     bar\n     @||}"
  ((foo "\n" "bar" "\n")))
(code #\@ "@foo{\n  @|| bar @||\n  @|| baz}"
  ((foo " bar " "\n" " baz")))
(code #\@ "@foo{bar\n     @|baz| bbb\n     @|x1 x2| x3 x4\n     @|| waaaah\n    }"
  ((foo "bar" "\n" baz " bbb" "\n" x1 x2 " x3 x4" "\n" " waaaah")))
(inside #\@ "foo bar baz"
  ("foo bar baz"))
(inside #\@ "foo @bar baz"
  ("foo " bar " baz"))
(inside #\@ "foo @bar{blah} baz"
  ("foo " (bar "blah") " baz"))
(inside #\@ "{{{"
  ("{{{"))
(inside #\@ "}}}"
  ("}}}"))
(inside #\@ "foo\n  bar\nbaz"
  ("foo" "\n" "  " "bar" "\n" "baz"))
(inside #\@ "  foo\n    bar\n  baz"
  ("  foo" "\n" "    " "bar" "\n" "  " "baz"))
(code #\\ "\\foo"
  (foo))
(code #\\ "\\foo[1]{bar\n          baz \\nested|{\\form{}}|\n        blah}"
  ((foo 1 "bar" "\n" "  " "baz " (nested "\\form{}") "\n" "blah")))
(inside #\\ "\\foo"
  (foo))
(inside #\\ "\\foo[1]{bar\n          baz \\nested|{\\form{}}|\n        blah}\n\\bar[]"
  ((foo 1 "bar" "\n" "  " "baz " (nested "\\form{}") "\n" "blah") "\n" (bar)))
(error #\@ "("
  0)
(error #\@ "@foo{"
  0)
(error #\\ "\\foo{"
  0)
(error #\@ "@foo{@bar{"
  5)
(error #\\ "\\foo{\\bar{"
  5)
(error #\@ "@foo{@bar{}"
  0)
(error #\@ "@foo{@bar|{}"
  5)
(error #\@ "@foo{@bar|-{}"
  5)
(error #\@ "@foo{@bar|-{}"
  5)
(error #\\ "\\foo{\\bar|-{}"
  5)
(error #\@ "@foo{@\""
  6)
(error #\\ "\\foo{\\\""
  6)
(error #\@ "@|1 2|"
  1)
(error #\@ "@||"
  1)
(error #\\ "\\|1 2|"
  1)
(error #\\ "\\||"
  1)
(code #\@ ""
  ())
(inside #\@ ""
  ())
(code #\\ ""
  ())
(inside #\\ ""
  ())
