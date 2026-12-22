#!chezscheme
(import (chezscheme) (test) (at-exp reader) (lang reader) (reading))

(test "ranges are half-open and count characters"
  (check-equal?
    '((1 2 a)
      (3 21 ((4 5 f) (6 8 10) (10 13 "hé ") (13 18 ((14 15 g) (16 17 "x"))) (18 20 " z"))))
    (ranges (read-annotated " a @f[10]{hé @g{x} z}")))
  (check-equal? '((0 1 "🙂") (2 3 b)) (ranges (read-inside-annotated "🙂@b"))))

(test "a command alone spans its datum without the command character"
  (check-equal? '((1 4 foo)) (ranges (read-annotated "@foo")))
  (check-equal? '((2 5 foo)) (ranges (read-annotated "@|foo|"))))

(test "a form without a command spans all of it"
  (check-equal? '((0 7 ((2 3 a) (5 6 "b")))) (ranges (read-annotated "@[a]{b}")))
  (check-equal? '((0 4 ((2 3 "a")))) (ranges (read-annotated "@{a}"))))

(test "a prefix spans its characters and its form the whole"
  (check-equal? '((0 9 ((1 2 quote) (0 9 ((2 4 unquote-splicing) (0 9 ((4 5 f) (6 8 "xy"))))))))
    (ranges (read-annotated "@',@f{xy}"))))

(test "a line break and the indentation after it share one range, with the blanks around"
  (check-equal?
    '((0 21 ((1 2 f) (3 4 "a") (4 11 "\n") (4 11 " ") (11 12 "b") (12 19 "\n") (12 19 "  ")
        (19 20 "c"))))
    (ranges (read-annotated "@f{a  \n    b\r\n     c}"))))

(test "the text of a line break's range is the source's own white space"
  (let* ([text "@verb[string-append]{\n    foo\n      bar\n  }"]
         [body (cddr (annotation-expression (car (read-annotated text))))])
    (check-equal? "foo\n      bar"
      (apply string-append
        (map (lambda (x)
               (let ([s (annotation-stripped x)] [source (annotation-source x)])
                 (cond
                   [(string=? s "\n")
                    (substring text (source-object-bfp source) (source-object-efp source))]
                   [(string=? s "  ") ""]
                   [else s])))
             body)))))

(test "merged text spans the string escapes and comments between its ends"
  (check-equal? '((0 16 ((1 2 f) (3 15 "xyz w")))) (ranges (read-annotated "@f{x@\"yz\" @;{}w}"))))

(test "a string from a nested escape spans its datum, until text joins it"
  (check-equal? '((0 11 ((1 2 f) (6 9 "s")))) (ranges (read-annotated "@f{@@|\"s\"|}")))
  (check-equal? '((0 12 ((1 2 f) (6 11 "sx")))) (ranges (read-annotated "@f{@@|\"s\"|x}")))
  (check-equal? '((0 12 ((1 2 f) (3 11 "xs")))) (ranges (read-annotated "@f{x@@|\"s\"|}"))))

(test "text around an escape and in balanced braces has its own range"
  (check-equal? '((0 2 "ab") (4 5 c) (6 7 1) (8 9 "d")) (ranges (read-inside-annotated "ab@|c 1|d")))
  (check-equal? '((0 9 ((1 2 f) (3 8 "a{b}c")))) (ranges (read-annotated "@f{a{b}c}"))))

(test "a barred symbol in an escape spans its characters"
  (check-equal? '((0 13 ((1 2 f) (5 9 '(6 9 |λ|)) (10 11 b)))) (ranges (read-annotated "@f{@|'|λ| b|}"))))

(test "a port read from its middle keeps the positions of its text"
  (let ([port (open-input-string "#!a/ b@c")])
    (get-string-n port 4)
    (check-equal? '((4 6 " b") (7 8 c)) (ranges (at-read-inside at port sfd)))))

(test "an error in inside text has its range"
  (check-equal? '(error 2 6) (error-range (lambda () (read-inside-annotated "a @f{x")))))

(test "an error of the plain reader names the position"
  (check-raises
    (lambda (c)
      (and (lexical-violation? c)
           (string=? (call-with-string-output-port (lambda (p) (display-condition c p)))
             "Exception in reader-read: missing closing } at char 2 of #<input port string>")))
    (read-code "a @f{x")))

(test "an error shows the text and what was missing"
  (check-raises
    (lambda (c)
      (string=? (call-with-string-output-port (lambda (p) (display-condition c p)))
        "Exception in reader-read: missing closing }!!| \"@f|!!{x\" at char 2 of text"))
    (read-annotated "a @f|!!{x")))
