#!chezscheme
(import (chezscheme) (test) (at-exp reader) (lang reader) (reading))

(define (tag command args body) (list 'tag command args body))
(define tagging (at-syntax-readtable (make-at-syntax #\@ values tag) default-readtable))

(define (with-plus readtable)
  (readtable-extend-terminating readtable #\+ (lambda (r c start) 'PLUS)))

(define (stripped x) (if (annotation? x) (annotation-stripped x) x))

(test "assemble receives each part as a list, or #f when the form lacks it"
  (check-equal?
    '((tag (f) #f ()) (tag (f) () #f) (tag (f) () ()) (tag (f) (1) ("x"))
      (tag #f #f ("x")) (tag #f (1) #f) (tag #f (1) ("x")))
    (read-code "@f{} @f[] @f[]{} @f[1]{x} @{x} @[1] @[1]{x}" tagging)))

(test "a command that is #f differs from no command"
  (check-equal? '((tag (#f) #f ("x")) (tag #f #f ("x"))) (read-code "@#f{x} @{x}" tagging))
  (check-equal? '((#f "x") ("x")) (read-code "@#f{x} @{x}"))
  (check-equal? '((#f "x") ("x")) (map stripped (read-annotated "@#f{x} @{x}"))))

(test "assemble is not called for a command alone or an escape"
  (check-equal? '(f (+ 1 2) g) (read-code "@f @(+ 1 2) @|g|" tagging)))

(test "assemble is called inside a prefix and for nested forms, innermost first"
  (check-equal? '('(tag (f) #f ("x"))) (read-code "@'f{x}" tagging))
  (check-equal? '((tag ((tag (f) #f ("a"))) #f ((tag (g) (1) #f)))) (read-code "@@f{a}{@g[1]}" tagging)))

(test "the parts are annotated when the reader annotates"
  (let* ([parts #f]
         [at (make-at-syntax #\@ values
               (lambda (command args body) (set! parts (list command args body)) 'x))])
    (read-annotated "@f[1]{a}" (at-syntax-readtable at default-readtable))
    (check-equal? '(((1 2 f)) ((3 4 1)) ((6 7 "a"))) (ranges parts))))

(test "a list assemble builds of annotated parts evaluates"
  (check-equal? '(tag (f) (1) ("a" (b)))
    (eval `(quote ,(car (read-annotated "@f[1]{a@|(b)|}" tagging))) (environment '(chezscheme)))))

(test "default-assemble appends the parts that are present"
  (check-equal? '(f 1 "a") (default-assemble '(f) '(1) '("a")))
  (check-equal? '(1 "a") (default-assemble #f '(1) '("a")))
  (check-equal? '(f) (default-assemble '(f) #f #f))
  (check-equal? '() (default-assemble #f #f '())))

(test "forms evaluate as the code they read as"
  (let ([evaluate (lambda (text) (eval (car (read-annotated text)) (environment '(chezscheme))))])
    (check-equal? "1 5 4" (evaluate "@string-append{1 @(number->string (+ 2 3)) 4}"))
    (check-equal? "/Note/: *This is _not_ a pipe*."
      (evaluate
        "(let* ([formatter (lambda (fmt) (lambda args (format fmt (apply string-append args))))]
                [bf (formatter \"*~a*\")] [it (formatter \"/~a/\")] [ul (formatter \"_~a_\")]
                [text string-append])
           @text{@it{Note}: @bf{This is @ul{not} a pipe}.})"))))

(test "any character may be the command character"
  (let ([lozenge (make-at-syntax #\◊ values default-assemble)])
    (check-equal? '("a@b " (f "x " (g "é") " ◊y"))
      (at-read-inside lozenge (open-input-string "a@b ◊f|!!{x |!!◊g{é} ◊y}!!|") #f))
    (check-equal? '(a@b (f 1 "c"))
      (read-code "a@b ◊f[1]{c}" (at-syntax-readtable lozenge default-readtable)))))

(test "two command characters may be used together"
  (let ([both (at-syntax-readtable (make-at-syntax #\◊ values default-assemble)
                (at-syntax-readtable at default-readtable))])
    (check-equal? '((f "a @b" (g 1 (h "c ◊d")))) (read-code "◊f{a @b◊g[1 @h{c ◊d}]}" both))))

(test "at-syntax-readtable leaves the readtable it extends unchanged"
  (check-equal? '(@foo) (read-code "\\@foo" default-readtable))
  (check (not (readtable-handler default-readtable #\@)))
  (check (procedure? (readtable-handler (at-syntax-readtable at default-readtable) #\@))))

(test "commands, arguments and escapes read with the base readtable"
  (let ([readtable (at-syntax-readtable at (with-plus default-readtable))])
    (check-equal? '((PLUS PLUS)) (read-code "@+[+]" readtable))
    (check-equal? '(((PLUS) (PLUS))) (read-code "@(+)[(+)]" readtable))
    (check-equal? '(PLUS) (read-code "@|+|" readtable))))

(test "a readtable extended after leaves commands and arguments as they were"
  (let ([readtable (with-plus (at-syntax-readtable at default-readtable))])
    (check-equal? '((PLUS (+ +) PLUS)) (read-code "(+ @+[+] +)" readtable))))

(test "datums inside a command read with the readtable around the form"
  (let ([readtable (with-plus (at-syntax-readtable at default-readtable))])
    (check-equal? '(((PLUS) +)) (read-code "@(+)[+]" readtable))))

(test "datum-readtable gives the readtable of arguments, made from the constructed one"
  (check-equal? '((f PLUS (g PLUS) "+") +)
    (read-code "@f[+ @g[+]]{+} +"
      (at-syntax-readtable (make-at-syntax #\@ with-plus default-assemble) default-readtable)))
  (check-equal? '((f a@b))
    (read-code "@f[a@b]"
      (at-syntax-readtable (make-at-syntax #\@ (lambda (rt) default-readtable) default-assemble)
        default-readtable))))

(test "the bracket that closes arguments keeps its meaning whatever their readtable"
  (let ([listing (lambda (rt)
                   (readtable-extend-datum-start rt #\[
                     (lambda (r c start) (cons 'list (reader-read-list r #\])))))]
        [closing (lambda (rt)
                   (readtable-extend-terminating rt #\] (lambda (r c start) 'close)))])
    (define (read-with datum-readtable text)
      (read-code text
        (at-syntax-readtable (make-at-syntax #\@ datum-readtable default-assemble) default-readtable)))
    (check-equal? '((f (list 1 (list 2)) 3)) (read-with listing "@f[[1 [2]] 3]"))
    (check-equal? '((f 1) 2) (read-with closing "@f[1] 2"))))

(test "at-read-inside reads commands and escapes with its readtable argument"
  (check-equal? '("+ " (f PLUS "+") " " PLUS "+" PLUS)
    (read-inside "+ @f[+]{+} @+@\"+\"@|+|" (with-plus default-readtable)))
  (check-equal? '((f (keyword "a") (b)) (c))
    (read-inside "@f[#:a {b}]@|{c}|" racket-readtable)))

(test "at-read-inside reads as Chez does without a readtable"
  (check-equal? '("+ " (+ +) " " +) (read-inside "+ @+[+] @|+|"))
  (check-equal? (read-inside "a @b[1]{c}")
    (at-read-inside at (open-input-string "a @b[1]{c}") #f default-readtable)))

(test "at-read-inside starts where the port is"
  (let ([port (open-input-string "head\na@b")])
    (get-line port)
    (check-equal? '("a" b) (at-read-inside at port #f))
    (check (eof-object? (peek-char port))))
  (let ([port (open-input-string "1234a\n      b")])
    (get-string-n port 4)
    (check-equal? '("a" "\n" "  " "b") (at-read-inside at port #f))))

(test "graph marks reach across arguments, commands and escapes"
  (define (shared? text first second)
    (let ([plain (read-code text)] [annotated (map stripped (read-annotated text))])
      (and (eq? (first plain) (second plain)) (eq? (first annotated) (second annotated)))))
  (check (shared? "@list[#0# #0=(a)]" cadar caddar))
  (check (shared? "#0=@list[#0#]" car cadar))
  (check (shared? "@(#0# . #0=(a))[x]" caaar cdaar))
  (let ([plain (read-inside "@|#0=(a) #0#|")] [annotated (map stripped (read-inside-annotated "@|#0=(a) #0#|"))])
    (check (eq? (car plain) (cadr plain)))
    (check (eq? (car annotated) (cadr annotated)))))

(test "forms read in R6RS mode"
  (check-equal? '((define x (f "it" "\n" (g "s") "'s " h "'s")))
    (read-all
      (make-reader (open-input-string "(define x @f{it\n@g|{s}|'s @h's})")
        (at-syntax-readtable at default-readtable) (read-mode r6rs)))))

(test "a # handler in command position reads its datum as the code around does"
  (define (reading c)
    (readtable-extend-dispatch default-readtable c
      (lambda (r c start) (list 'read (reader-read r)))))
  (for-each
    (lambda (c)
      (check-equal? '(((read (ab)) "x"))
        (read-code (format "@#~a(a|b|){x}" c) (at-syntax-readtable at (reading c)))))
    '(#\t #\e #\%)))

(test "a bar ends a primitive and a gensym in command position"
  (check-equal? '((($primitive car) "x")) (read-code "@#%car|{x}|"))
  (let ([form (car (read-code "@#:g|{x}|"))])
    (check (gensym? (car form)))
    (check-equal? '("g" "x") (list (symbol->string (car form)) (cadr form)))))

(test "at-syntax? tells an at-syntax from other objects"
  (check (at-syntax? at))
  (check (not (at-syntax? default-readtable))))

(test "datums read as Chez's reader reads them"
  (check-equal? '(foo { bar }) (read-code "@foo {bar}"))
  (let ([key (cadar (read-code "@foo[#:x y]"))])
    (check (gensym? key))
    (check-equal? "x" (symbol->string key)))
  (check-equal? '(a (f b "#c")) (read-code "a @f{@|b|#c}"))
  (check-equal? '((f 1\|a 2)) (read-code "@f[1|a 2]")))

(test "arguments of the wrong type are refused by the procedure called"
  (define-syntax who
    (syntax-rules ()
      [(_ expression)
       (guard (c [(assertion-violation? c) (condition-who c)]) expression 'none)]))
  (check-equal? 'make-at-syntax (who (make-at-syntax "@" values default-assemble)))
  (check-equal? 'make-at-syntax (who (make-at-syntax #\space values default-assemble)))
  (check-equal? 'make-at-syntax (who (make-at-syntax #\@ #t default-assemble)))
  (check-equal? 'make-at-syntax (who (make-at-syntax #\@ values #f)))
  (check-equal? 'at-syntax-readtable (who (at-syntax-readtable #\@ default-readtable)))
  (check-equal? 'at-syntax-readtable (who (at-syntax-readtable at #f)))
  (check-equal? 'at-syntax-readtable
    (who (at-syntax-readtable (make-at-syntax #\@ (lambda (rt) #f) default-assemble)
           default-readtable)))
  (check-equal? 'default-assemble (who (default-assemble 'f '() '())))
  (check-equal? 'default-assemble (who (default-assemble '(f) 1 '())))
  (check-equal? 'default-assemble (who (default-assemble '(f) '(a) "x")))
  (check-equal? 'at-read-inside (who (at-read-inside at "text" #f)))
  (check-equal? 'at-read-inside (who (at-read-inside at (open-bytevector-input-port (bytevector)) #f)))
  (check-equal? 'at-read-inside
    (who (at-read-inside at (make-custom-textual-input-port "text" (lambda (s i n) 0) #f #f #f) #f)))
  (check-equal? 'at-read-inside (who (at-read-inside at (open-input-string "") "text")))
  (check-equal? 'at-read-inside (who (at-read-inside #\@ (open-input-string "") #f)))
  (check-equal? 'at-read-inside (who (at-read-inside at (open-input-string "") #f #f))))
