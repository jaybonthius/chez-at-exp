# chez-at-exp

Racket's [at-expressions](https://docs.racket-lang.org/scribble/reader.html) for Chez Scheme: text with code in it, read as ordinary Scheme data.

```scheme
#!at-exp lang/chez
(library (greeting)
  (export greet)
  (import (chezscheme))
  (define (greet name)
    @string-append{Hello, @|name|!}))
```

`@string-append{Hello, @|name|!}` reads as `(string-append "Hello, " name "!")`. A file that starts with a language line needs the loader of [chez-lang](https://github.com/jaybonthius/chez-lang).

## `(at-exp reader)`

| Procedure | What it does |
|---|---|
| `(make-at-syntax char datum-readtable assemble)` | An immutable at-syntax whose forms start with `char`. `datum-readtable` takes the readtable with forms in it and returns the one that reads `[...]`; `values` keeps it. `assemble` builds the datum of a form. |
| `(assemble command args body)` | Called for each form that has a `[...]` or `{...}` part. Each argument is a list, or `#f` when the form lacks that part; `command` is a list of one datum. |
| `(default-assemble command args body)` | Appends the three, as Racket does: `(command arg ... body ...)`. |
| `(at-syntax? object)` | Whether `object` is an at-syntax. |
| `(at-syntax-readtable at-syntax readtable)` | `readtable`, a chez-lang readtable, extended to read forms in Scheme code. |
| `(at-read-inside at-syntax port sfd)` `(at-read-inside at-syntax port sfd readtable)` | Reads the port to its end as text and returns a list of strings and datums, annotated when `sfd` is not `#f`. `readtable` reads the datums in commands, arguments and escapes; it is `default-readtable` when absent. |

`@#f{x}` calls `assemble` with `(#f)`, `#f` and `("x")`, and `@{x}` with `#f`, `#f` and `("x")`.

Strings are annotated like any other datum. A range holds positions of the port, and excludes its end. A line break and the spaces after it have the same range, which covers the blanks before the break and the indentation after it. An error is a `&lexical` violation, with a `&source` condition when the reader annotates.

To read a file, use chez-lang's `open-source-port`, which returns a string port of the file's text and its `sfd`. An ordinary file port gives the same data, but its positions, and so the ranges, count bytes, and it is many times slower.

Nested brackets, `[...]` or `@|...|`, take about 3 KB of memory for each level until they close, so a megabyte of unclosed `@a[` takes about 1 GB: a program that reads text from strangers should limit its size.

```scheme
(import (chezscheme) (at-exp reader))

(define at (make-at-syntax #\@ values default-assemble))
(at-read-inside at (open-input-string "Hello @b[1]{big} world") #f)
; => ("Hello " (b 1 "big") " world")
```

## `(at-exp lang)`

The meta-language `at-exp`: `#!at-exp` before the name of another language adds `@` forms to it.

## Differences from Racket

The grammar is Racket's. The datums in it are Chez's, and these are the differences a document is likely to meet:

- `#:key` is a gensym, and `{` and `}` are symbols, unless the readtable says otherwise.
- `#` ends a symbol, and a bar does not quote inside a token that starts with a digit, a sign or a dot: `-|a|` is a symbol with two bars in it.
- A backslash at the end of a line in a string literal also skips the indentation of the next line, so `"a\` before `   b"` is `"ab"`, not `"a   b"`.
- A carriage return, U+0085 or U+2028 ends a `;` comment. In a string literal each is read as a newline, as is a carriage return with a newline or U+0085 after it.
- `(a . < . b)`, Racket's infix notation, is an error.
- A comment in place of a command, `@#;x` or `@#|x|#`, is an error before the comment is read.

## Building

It needs threaded Chez Scheme 10.4.1, with [chez-lang](https://github.com/jaybonthius/chez-lang) and [chez-test](https://github.com/jaybonthius/chez-test) beside this folder or named by `LANG_DIR` and `TEST_DIR`.

```sh
make SCHEME=/path/to/chez-10.4.1/scheme deps build test
```

`make compare` reads the tests' texts and random ones with this library and with Racket's reader; `DOCUMENTS` and `EXTENSION` add folders of files. `make record` writes Racket's results to `tests/recorded.ss`, which `make test` checks, so the tests need no Racket. `make bench` times the reader.

The grammar and part of the tests come from Racket; see [LICENSE-MIT](LICENSE-MIT).
