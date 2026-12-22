("a command alone is the command, not a list"
  (code "@foo" foo)
  (code "@foo @bar" foo bar)
  (code "(a @foo b)" (a foo b)))

("a command with arguments, a body or both is a list of them in order"
  (code "@foo[bar]" (foo bar))
  (code "@foo{bar}" (foo "bar"))
  (code "@foo[1 (* 2 3)]{bar}" (foo 1 (* 2 3) "bar")))

("an empty argument list or an empty body still makes a list"
  (code "@foo[]" (foo))
  (code "@foo{}" (foo))
  (code "@foo[]{}" (foo))
  (code "@foo[ ]{bar}" (foo "bar")))

("without a command a form is the list of its arguments and body"
  (code "@{}" ())
  (code "@[]" ())
  (code "@[]{}" ())
  (code "@{foo bar}" ("foo bar"))
  (code "@[1 a]" (1 a))
  (code "@[1 a]{b}" (1 a "b"))
  (code "@{a @{b} @[3]}" ("a " ("b") " " (3))))

("a command may be any datum"
  (code "@(lambda (x) x){blah}" ((lambda (x) x) "blah"))
  (code "@\"a\"[1]" ("a" 1))
  (code "@12[1]" (12 1))
  (code "@#t[1]" (#t 1))
  (code "@#f{x}" (#f "x"))
  (code "@#(1 a)[2]" (#(1 a) 2))
  (code "@(a . b)[x]" ((a . b) x))
  (code "@.5" 0.5)
  (code "@..." ...))

("a bar ends a command that is a boolean, a number or a character"
  (code "@#t|{a}| @#T|{a}| @#f|{a}| @#F|{a}|" (#t "a") (#t "a") (#f "a") (#f "a"))
  (code "@#e1.5|{a}| @#E1.5|{a}| @#i1/2|{a}| @#I1/2|{a}|" (3/2 "a") (3/2 "a") (0.5 "a") (0.5 "a"))
  (code "@#x1f|{a}| @#X1f|{a}| @#o17|{a}| @#O17|{a}|" (31 "a") (31 "a") (15 "a") (15 "a"))
  (code "@#b11|{a}| @#B11|{a}| @#d11|{a}| @#D11|{a}|" (3 "a") (3 "a") (11 "a") (11 "a"))
  (code "@#\\a|{b}|" (#\a "b")))

("a command may itself be an at-form"
  (code "@@foo{bar}" (foo "bar"))
  (code "@@foo{bar}{baz}" ((foo "bar") "baz"))
  (code "@@foo[1]{bar}[2]{baz}" ((foo 1 "bar") 2 "baz"))
  (code "@@@foo{a}{b}{c}" (((foo "a") "b") "c"))
  (code "@@{a}{b}" (("a") "b")))

("the parts of a form touch"
  (code "@foo [bar]" foo (bar))
  (code "@foo[bar] {baz}" (foo bar) (baz))
  (code "@foo\n{baz}" foo (baz))
  (code "@a{b @c [d] @e {f}}" (a "b " c " [d] " e " {f}"))
  (code "@a{b @c[d] {f}}" (a "b " (c d) " {f}")))

("a form ends after one argument list and one body"
  (code "@foo[bar][baz]" (foo bar) (baz))
  (code "@foo{bar}{baz}" (foo "bar") (baz))
  (code "@foo{bar}[baz]" (foo "bar") (baz))
  (code "@a{@b[1][2]{c}{d}}" (a (b 1) "[2]{c}{d}"))
  (code "@a{@b{c}{d}[e]}" (a (b "c") "{d}[e]")))

("the command character is ordinary inside a symbol, a string and a character"
  (code "foo@ fo@o" foo@ fo@o)
  (code "@foo@bar{x}" (foo@bar "x"))
  (code "\"a@b{c}\"" "a@b{c}")
  (code "#\\@" #\@)
  (code "\\@foo |@foo|" @foo @foo))

("a symbol command ends at a bracket, brace, quote, comma, semicolon, bar or space"
  (code "@a(b)" a (b))
  (code "@a'b" a 'b)
  (code "@a`b" a `b)
  (code "@a,b" a ,b)
  (code "@a\"b\"" a "b")
  (code "@a;b" a)
  (code "@a|b|" a b)
  (code "@x{@a(b) @a'b @a`b @a,b @a\"b\" @a;b @a|b| @a) @a] @a}"
    (x a "(b) " a "'b " a "`b " a ",b " a "\"b\" " a ";b " a "|b| " a ") " a "] " a)))

("a symbol command takes the punctuation a symbol may hold"
  (code "@{@foo. @foo: @foo! @foo-bar @foo?}" (foo. " " foo: " " foo! " " foo-bar " " foo?)))

("each quoting prefix wraps the whole form"
  (code "@'foo{a}" '(foo "a"))
  (code "@`foo{a}" `(foo "a"))
  (code "@,foo{a}" ,(foo "a"))
  (code "@,@foo{a}" ,@(foo "a"))
  (code "@#'foo{a}" #'(foo "a"))
  (code "@#`foo{a}" #`(foo "a"))
  (code "@#,foo{a}" #,(foo "a"))
  (code "@#,@foo{a}" #,@(foo "a")))

("prefixes stack, the first outermost"
  (code "@`',@foo{a}" `',@(foo "a"))
  (code "@#`#'#,@foo{a}" #`#'#,@(foo "a")))

("a prefix applies to every shape of form"
  (code "@'foo" 'foo)
  (code "@'foo[1]" '(foo 1))
  (code "@'foo[1]{a}" '(foo 1 "a"))
  (code "@'{a}" '("a"))
  (code "@'[1]" '(1))
  (code "@'|{a}|" '("a"))
  (code "@'(a b)" '(a b))
  (code "@'(a b){c}" '((a b) "c"))
  (code "@'|a|" 'a)
  (code "@'@foo{a}{b}" '((foo "a") "b"))
  (code "@`foo[@,bar{a}]{b @,c d}" `(foo ,(bar "a") "b " ,c " d"))
  (inside "a @'b{c} d" "a " '(b "c") " d"))

("a quoted string is not merged with the text around it"
  (code "@f{x@'\"y\"z}" (f "x" '"y" "z")))

("arguments are read as code"
  (code "@f[#:style 'big \"x\" #\\a #(1) (a . b)]" (f (keyword "style") 'big "x" #\a #(1) (a . b)))
  (code "@f[a\n  b\t c ]" (f a b c))
  (code "@f[a ; ] c\n b]" (f a b))
  (code "@f[a #;b #| ] |# c]" (f a c))
  (code "@f[[a] (b [c])]" (f (a) (b (c)))))

("arguments hold at-forms, which nest"
  (code "@f[@g{a}]{b}" (f (g "a") "b"))
  (code "@f[1 @g 2 @h[3]4]" (f 1 g 2 (h 3) 4))
  (code "@f[@g[@h{a @i[@j{b}]}]]" (f (g (h "a " (i (j "b"))))))
  (code "@f['@g{a} (b @h{c})]" (f '(g "a") (b (h "c")))))

("a bar in arguments quotes a symbol"
  (code "@f[|a b|]" (f |a b|))
  (code "@(f |a b|)[|]|]" ((f |a b|) |]|)))

("text in a body is one string for each line"
  (code "@f{a \"b\" (`c'?) \\n #| ; |#}" (f "a \"b\" (`c'?) \\n #| ; |#"))
  (code "@f{a\nb}" (f "a" "\n" "b")))

("balanced braces are text"
  (code "@f{a{b}c}" (f "a{b}c"))
  (code "@f{{{}}{}}" (f "{{}}{}"))
  (code "@f{a{b\nc}d}" (f "a{b" "\n" "c}d"))
  (code "@f{a{@g{b}}c}" (f "a{" (g "b") "}c")))

("at-forms in a body are elements among the text"
  (code "@f{a @b{c} d}" (f "a " (b "c") " d"))
  (code "@f{a @b d}" (f "a " b " d"))
  (code "@f{a @(b 2) d}" (f "a " (b 2) " d"))
  (code "@f{@a@b}" (f a@b))
  (code "@f{@a[]@b[]}" (f (a) (b)))
  (code "@f{@a{@b{@c{d}}}}" (f (a (b (c "d")))))
  (code "@f{a@[1]b@{c}d}" (f "a" (1) "b" ("c") "d")))

("a string escape is merged with the text around it"
  (code "@f{x@\"y\"z}" (f "xyz"))
  (code "@f{@\"}\"}" (f "}"))
  (code "@f{@\"a\"@\"b\"}" (f "ab"))
  (code "@f{x@\"\"z}" (f "xz"))
  (code "@f{a\n@\"b\"\nc}" (f "a" "\n" "b" "\n" "c"))
  (inside "x@\"@\"z" "x@z"))

("a string escape is not merged across a line break"
  (code "@f{a@\"\\n\"b\nc}" (f "a\nb" "\n" "c")))

("a string with a body is a form, not an escape"
  (code "@f{x@\"a\"{b}c}" (f "x" ("a" "b") "c")))

("|{ opens a body that only }| closes"
  (code "@f|{a}|" (f "a"))
  (code "@f|{a } b { c}|" (f "a } b { c"))
  (code "@f[1]|{a}|" (f 1 "a"))
  (code "@|{a}|" ("a"))
  (code "@[1]|{a}|" (1 "a"))
  (code "@f|{}|" (f)))

("in an alternative body only a prefixed command character starts a form"
  (code "@f|{a @b{c} |@b{c}}|" (f "a @b{c} " (b "c")))
  (code "@f|{@}|" (f "@"))
  (code "@f|{a | b |}|" (f "a | b |")))

("alternative delimiters balance"
  (code "@f|{a |{b}| c}|" (f "a |{b}| c")))

("a nested form chooses its own delimiters"
  (code "@f|{|@g{a @h{b}}}|" (f (g "a " (h "b"))))
  (code "@f|{|@g|{a @h |@h{b}}|}|" (f (g "a @h " (h "b"))))
  (code "@f{@g|{a}b}|c}" (f (g "a}b") "c"))
  (code "@f|<{|<@g|{|@h{x} |<@i}|}>|" (f (g (h "x") " |<@i"))))

("punctuation in a delimiter is mirrored in its close"
  (code "@f|<<<{a}>>>|" (f "a"))
  (code "@f|([<{a}>])|" (f "a"))
  (code "@f|)]>{a}<[(|" (f "a"))
  (code "@f|!-{a}-!|" (f "a"))
  (code "@f||{a}||" (f "a"))
  (code "@f|--{a}@|{b}--|" (f "a}@|{b")))

("where a nested opening and a close overlap, the first to begin counts"
  (code "@f|}{a}{|" (f "a"))
  (code "@f|}{a|}{b}{|c}{|" (f "a|}{b}{|c"))
  (code "@f|}!{a|}!{b}!{|c}!{|" (f "a|}!{b}!{|c"))
  (code "@f|}{a||}{b}{|}{|" (f "a||}{b}{|"))
  (error "@f|}{a|}{|" 0 10))

("a form in a body with punctuation needs the same punctuation"
  (code "@f|!!{@a |@b |!@c |!!@d{e}}!!|" (f "@a |@b |!@c " (d "e")))
  (code "@f|<<{|<<{a}>>| }>| }|}>>|" (f "|<<{a}>>| }>| }|")))

("escapes and comments in an alternative body take its prefix"
  (code "@f|{a|@\"@\"b}|" (f "a@b"))
  (code "@f|{a|@|b c|d}|" (f "a" b c "d"))
  (code "@f|{a|@||b}|" (f "a" "b"))
  (code "@f|{a|@;{b}c |@;{d @;{e}}}|" (f "ac "))
  (code "@f|{a|@;b\n  c}|" (f "ac"))
  (code "@f|{a @;{b} @|c|}|" (f "a @;{b} @|c|"))
  (code "@f|!{a|!@'b[1]}!|" (f "a" '(b 1))))

("a letter, digit or space does not make a delimiter"
  (code "@f|a|{b}" f a (b))
  (code "@f| {b}|" f | {b}|)
  (code "@f{@g|\r{b}\r|}" (f g "|\r{b}\r|"))
  (code "@f{@g|\f{b}\f|}" (f g "|\f{b}\f|")))

("bars around one expression in code are that expression"
  (code "@|foo|" foo)
  (code "@|(a b)|" (a b))
  (code "@| foo |" foo)
  (code "@|\"a\"|" "a")
  (code "@|@f{a}|" (f "a")))

("an escape takes no arguments and no body"
  (code "@|foo|[1]{a}" foo (1) (a))
  (code "@f{@|foo|[1]{a}}" (f foo "[1]{a}"))
  (code "@f{@|(g 1)|{a}}" (f (g 1) "{a}")))

("an escape separates an expression from the text it touches"
  (code "@f{a@|b|.}" (f "a" b "."))
  (code "@f{a@|3|.}" (f "a" 3 ".")))

("an escape in a body holds any number of expressions"
  (code "@f{a@|1 (+ 2 3) 4|b}" (f "a" 1 (+ 2 3) 4 "b"))
  (code "@f{a@|*\n   *|b}" (f "a" * * "b"))
  (code "@f{a@||b}" (f "a" "b"))
  (code "@f{@||}" (f))
  (code "@f{@|@g{a} @h|}" (f (g "a") h)))

("strings in an escape are not merged"
  (code "@f{a@|\"b\"|c}" (f "a" "b" "c"))
  (code "@f{a@|\"b\" \"c\"|d}" (f "a" "b" "c" "d"))
  (code "@f{@\"a\"@|\"b\"|@\"c\"}" (f "a" "b" "c")))

("an empty escape keeps the strings beside it apart"
  (code "@f{a@||b@|\n   |c}" (f "a" "b" "c"))
  (code "@f{a@||@||b}" (f "a" "b"))
  (code "@f{a@||@\"b\"c}" (f "a" "bc")))

("a bar ends a symbol in an escape, but quotes one inside a list"
  (code "@f{@|a|b}" (f a "b"))
  (code "@f{@|(a |b c|)|d}" (f (a |b c|) "d")))

("comments are skipped in an escape"
  (code "@|a ; b |\n|" a)
  (code "@|a @;b |\n|" a)
  (code "@f{@|a #;b #|c|# d|}" (f a d)))

("a bar before a brace opens a body in code and an escape in text"
  (code "@||{a}||" ("a"))
  (code "@f{@||{a}}" (f "{a}"))
  (code "@f{@|{a}|}" (f (a)))
  (inside "@||{a}" "{a}"))

("a line comment ends after the next line's blanks"
  (code "@f{a @; b\n   c}" (f "a c"))
  (code "@f{a@;\n \t c}" (f "ac"))
  (code "@f{a@; {[(\" @ \nb}" (f "ab"))
  (code "(1 @; 2 )\n 3)" (1 3))
  (code "@f[1 @; ]\n 2]" (f 1 2))
  (inside "a@;b\n  c" "ac"))

("a line comment leaves a following empty line"
  (code "@f{a @;b\n\n   c}" (f "a " "\n" "c")))

("a line comment may end the input"
  (code "a @;b" a)
  (code "@;" )
  (inside "a@;b" "a"))

("a body comment holds a balanced body"
  (code "@f{a@;{b {c} d}e}" (f "ae"))
  (code "@f{a@;{b\n c}d}" (f "ad"))
  (code "@f{a@;{b @c{} @;{d}}e}" (f "ae"))
  (code "(1 @;{2 )} 3)" (1 3))
  (code "@f[1 @;{2 ]} 3]" (f 1 3))
  (code "@f{@|1 @;{2 |} 3|}" (f 1 3))
  (inside "a@;{b}c" "ac"))

("a body comment may use an alternative delimiter"
  (code "@f{a@;|{b } c}|d}" (f "ad"))
  (code "@f{a@;|<{b }| c}>|d}" (f "ad")))

("a form in a body comment must be well formed"
  (error "@f{@;{@g[1" 8 10)
  (error "@;{@ b}" 3 5))

("text on both sides of a comment is one string"
  (code "@f{a@;{b}c@\"d\"@;{e}f}" (f "acdf")))

("spaces inside a one-line body are kept"
  (code "@f{ a }" (f " a "))
  (code "@f{  a  b   }" (f "  a  b   "))
  (code "@f{ }" (f " "))
  (code "@f[1]{ a }" (f 1 " a "))
  (code "@f{ @a }" (f " " a " ")))

("a line break after the opening or before the closing is dropped"
  (code "@f{a\n}" (f "a"))
  (code "@f{\na}" (f "a"))
  (code "@f{\n  a\n}" (f "a"))
  (code "@f{\n  @a\n  }" (f a))
  (code "@f|{\n  a\n}|" (f "a"))
  (code "@{\n  a\n}" ("a")))

("only one line break is dropped at each end"
  (code "@f{\n\n  a\n\n}" (f "\n" "a" "\n"))
  (code "@f{\n  a\n\n\n  b\n}" (f "a" "\n" "\n" "\n" "b")))

("a body of only line breaks keeps them all"
  (code "@f{\n}" (f "\n"))
  (code "@f{\n  }" (f "\n"))
  (code "@f{\n\n\n}" (f "\n" "\n" "\n"))
  (code "@f{  \n  \n }" (f "\n" "\n")))

("blanks before a line break are dropped"
  (code "@f{a  \n b\t\n c}" (f "a" "\n" "b" "\n" "c"))
  (code "@f{a\n   \n b}" (f "a" "\n" "\n" "b"))
  (code "@f{ \n a}" (f "a")))

("indentation beyond the leftmost line is a string of spaces"
  (code "@f{\n  a\n    b\n  c}" (f "a" "\n" "  " "b" "\n" "c"))
  (code "@f{\n    a\n   b\n  c}" (f "  " "a" "\n" " " "b" "\n" "c"))
  (code "@f{\n  a\n    @b\n}" (f "a" "\n" "  " b))
  (code "@f{\n  @a\n   @b\n}" (f a "\n" " " b)))

("an empty line and the closing line have no part in the indentation"
  (code "@f{\n    a\n\n  \n    b\n  }" (f "a" "\n" "\n" "\n" "b")))

("text on the opening line counts by its column but is not indented"
  (code "@f{a\n     b\n   c}" (f "a" "\n" "  " "b" "\n" "c"))
  (code "@f{ a\n     b\n    c}" (f " a" "\n" "  " "b" "\n" " " "c"))
  (code "@f{a\n b\n   c}" (f "a" "\n" "b" "\n" "  " "c"))
  (code "@f{a\n     b}" (f "a" "\n" "  " "b"))
  (code "@f[1\n  2]{a\n      b}" (f 1 2 "a" "\n" " " "b"))
  (code "@f|<{a\n      b}>|" (f "a" "\n" " " "b")))

("the opening column is that of the body in its line"
  (code "x\n  @f{a\n       b}" x (f "a" "\n" "  " "b"))
  (code "\t@f{a\n            b}" (f "a" "\n" " " "b"))
  (code "x\r@f{a\n    b}" x (f "a" "\n" " " "b"))
  (code "@f[1\t]{a\n  b\n   c}" (f 1 "a" "\n" "b" "\n" " " "c"))
  (code "@f{x @g{a\n         b}}" (f "x " (g "a" "\n" " " "b"))))

("each form has its own indentation"
  (code "@f{\n  a\n    @g{b\n       c\n        d}\n  e}"
    (f "a" "\n" "  " (g "b" "\n" "c" "\n" " " "d") "\n" "e")))

("a tab reaches the next multiple of eight columns"
  (code "@f{\n\ta\n        b\n   \t c}" (f "a" "\n" "b" "\n" " " "c")))

("an escape keeps spaces at the ends of a line"
  (code "@f{\n  @|| a @||\n  @|| b}" (f " a " "\n" " b"))
  (code "@f{@||\n  a\n  @||}" (f "\n" "a" "\n")))

("a comment keeps its line's indentation"
  (code "@f{\n  a\n @;b\n  c}" (f " " "a" "\n" "c"))
  (code "@f{\n  a\n    @;{b}c\n}" (f "a" "\n" "  " "c")))

("a carriage return before a newline is part of the line break"
  (code "@f{\r\n  a \r\n   b\r\n}" (f "a" "\n" " " "b"))
  (code "@f{a@;b\r\n  c}" (f "ac")))

("a carriage return alone is text"
  (code "@f{a \r b}" (f "a \r b")))

("characters outside ASCII are ordinary"
  (code "@λ{héllo 世界 @β{🙂}}" (λ "héllo 世界 " (β "🙂")))
  (code "@f{🙂a\n     b}" (f "🙂a" "\n" "  " "b")))

("inside reading takes the whole input as text"
  (inside "")
  (inside "a" "a")
  (inside "a @b{c} @(d) @e" "a " (b "c") " " (d) " " e)
  (inside "a @|b 1| c" "a " b 1 " c"))

("inside reading keeps the first and last line breaks and unbalanced braces"
  (inside "\na\n" "\n" "a" "\n")
  (inside "\n\n" "\n" "\n")
  (inside "}{ |{ }|" "}{ |{ }|"))

("inside reading measures indentation from the start of the input"
  (inside "  a\n    b\n  c" "  a" "\n" "    " "b" "\n" "  " "c")
  (inside "a\n  " "a" "\n" "  ")
  (inside "a\n  \nb" "a" "\n" "\n" "b"))

("a body or argument list that is not closed is an error where its form or list starts"
  (error "@f{" 0 3)
  (error "\n @f{x" 2 6)
  (error "@f{@g{x}" 0 8)
  (error "@f{@g{x" 3 7)
  (error "@f{a{b}" 0 7)
  (error "@f|!!{x}" 0 8)
  (error "@f[1" 2 4)
  (error "@f{a@g[1" 6 8)
  (error "@f{a@;{b" 4 8))

("an escape that is not closed is an error at its bar"
  (error "@|a" 1 3)
  (error "@f{x@|a" 5 7))

("a command character without a command is an error"
  (error "@" 0 1)
  (error "@'" 0 2)
  (error "@f{a @" 5 6)
  (error "(a @)" 4 5)
  (error "@f{@}" 4 5))

("space after the command character or a prefix is an error"
  (error "@ x" 0 2)
  (error "@\nx" 0 2)
  (error "@' x" 0 3)
  (error "@f{a @ b}" 5 7))

("a comment is not a command"
  (error "@#;x y" 0 1)
  (error "@#|c|# y" 0 1)
  (error "@@;x\ny" 0 5))

("an escape in code that does not hold one expression is an error"
  (error "@||" 1 3)
  (error "@|1 2|" 1 6)
  (error "@'||" 2 4))

("a dot is neither a command nor an argument"
  (error "@." 1 2)
  (error "@f[a . b]" 5 6))
