#!chezscheme
(import (chezscheme) (test) (at-exp reader) (lang reader) (reading))

(define (repeat n s)
  (call-with-string-output-port
    (lambda (port) (do ([k 0 (fx+ k 1)]) ((fx= k n)) (put-string port s)))))

;; CPU time outside the collector, whose share grows with the heap and
;; would hide whether the reader's own work is linear.
(define (cpu-seconds thunk repeats)
  (define (seconds time) (+ (time-second time) (/ (time-nanosecond time) 1e9)))
  (let ([before (statistics)])
    (do ([r 0 (fx+ r 1)]) ((fx= r repeats)) (thunk))
    (let ([used (sstats-difference (statistics) before)])
      (- (seconds (sstats-cpu used)) (seconds (sstats-gc-cpu used))))))

;; The best of three runs, each repeated until it takes 5 ms, well above the
;; clock's resolution.
(define (seconds-per-call thunk)
  (collect (collect-maximum-generation))
  (let ([repeats (let loop ([repeats 1])
                   (if (or (>= (cpu-seconds thunk repeats) 0.005) (fx>= repeats 4096))
                       repeats
                       (loop (fx* repeats 2))))])
    (let loop ([k 0] [best +inf.0])
      (if (fx= k 3)
          (/ best repeats)
          (loop (fx+ k 1) (min best (cpu-seconds thunk repeats)))))))

(define (outcome read text)
  (guard (c [(lexical-violation? c) 'error]) (read text) 'read))

(define megabyte 1000000)

;; Input sixteen times as large takes less than 64 times as long: linear time
;; takes about 16 times, quadratic about 256, and 64 leaves a factor of four
;; each way for noise and for the large input outgrowing the processor's
;; caches.
(define (check-hostile name expected read make-input)
  (test name
    (let* ([unit (string-length (make-input 1))]
           [make (lambda (size) (make-input (fxquotient size unit)))]
           [small (make (fxquotient megabyte 64))]
           [large (make (fxquotient megabyte 4))]
           [small-seconds (seconds-per-call (lambda () (outcome read small)))]
           [large-seconds (seconds-per-call (lambda () (outcome read large)))]
           [ratio (/ large-seconds small-seconds)])
      (check-equal? expected (outcome read (make megabyte)))
      (unless (< ratio 64)
        (printf "~a: ~a chars in ~,5f s, ~a chars in ~,5f s\n"
          name (string-length small) small-seconds (string-length large) large-seconds))
      (check (< ratio 64)))))

(define (check-text name make-input)
  (check-hostile name 'read read-inside-annotated make-input))

(define (check-code name make-input)
  (check-hostile name 'read read-annotated make-input))

(define (check-unterminated name make-input)
  (check-hostile (string-append "unterminated: " name) 'error read-annotated make-input))

(define (nested open middle close)
  (lambda (n) (string-append (repeat n open) middle (repeat n close))))

(check-text "a megabyte of one line" (lambda (n) (repeat n "a")))
(check-text "a megabyte of lines" (lambda (n) (repeat n "some text\n")))
(check-text "a megabyte of empty lines" (lambda (n) (repeat n "\n")))
(check-text "a megabyte of blanks" (lambda (n) (repeat n " ")))
(check-text "blanks that end no line" (lambda (n) (repeat n "a   \t ")))
(check-text "deeper and deeper indentation"
  (lambda (n)
    (let ([lines (isqrt n)])
      (call-with-string-output-port
        (lambda (port)
          (do ([i 0 (fx+ i 1)]) ((fx= i lines))
            (put-string port (make-string i #\space))
            (put-string port "a\n")))))))
(check-text "string escapes that merge" (lambda (n) (repeat n "a@\"b\"")))
(check-text "empty escapes" (lambda (n) (repeat n "@||")))
(check-text "small forms" (lambda (n) (repeat n "@a[1]{b}")))
(check-text "line comments" (lambda (n) (repeat n "a@;b\n")))
(check-code "braces beside each other" (lambda (n) (string-append "@f{" (repeat n "{}") "}")))
(check-code "arguments beside each other" (lambda (n) (string-append "@f[" (repeat n "1 ") "]")))

(check-code "nested bodies" (nested "@a{" "b" "}"))
(check-code "nested bodies on one line, each with a line of its own"
  (nested "@a{" "b" "\n c}"))
(check-code "nested bodies, each a line deeper" (nested "@a{\n" "b" "\n}"))
(check-code "nested alternative bodies" (nested "|@a|{" "b" "}|"))
(check-code "nested arguments" (nested "@a[" "b" "]"))
(check-code "nested arguments and bodies" (nested "@a[@b{" "c" "}]"))
(check-code "nested command forms" (nested "@" "a" "{b}"))
(check-code "nested command lists" (nested "@(" "a" ")"))
(check-code "nested escapes" (nested "@f{@|" "a" "|}"))
(check-code "nested comments" (nested "@;{" "a" "}"))
(check-code "nested braces"
  (lambda (n) (string-append "@f{" ((nested "{" "a" "}") n) "}")))
(check-code "many prefixes" (lambda (n) (string-append "@" (repeat n "'") "a{b}")))

(check-code "a long delimiter"
  (lambda (n) (string-append "@f|" (repeat n "!") "{a}" (repeat n "!") "|")))
(check-code "a long delimiter and many characters that start it"
  (lambda (n) (string-append "@f|" (repeat n "!") "{" (repeat n "|") "}" (repeat n "!") "|")))

(check-code "a delimiter of bars and text of bars"
  (lambda (n) (string-append "@f" (repeat n "|") "{" (repeat n "|") "}" (repeat n "|"))))

(check-unterminated "nested bodies" (lambda (n) (repeat n "@a{")))
(check-unterminated "nested alternative bodies" (lambda (n) (repeat n "@a|{|")))
(check-unterminated "nested arguments" (lambda (n) (repeat n "@a[")))
(check-unterminated "nested command lists" (lambda (n) (repeat n "@(")))
(check-unterminated "nested escapes" (lambda (n) (repeat n "@f{@|")))
(check-unterminated "nested comments" (lambda (n) (repeat n "@;{")))
(check-unterminated "nested braces" (lambda (n) (string-append "@f{" (repeat n "{"))))
(check-unterminated "command characters" (lambda (n) (repeat n "@")))
(check-unterminated "prefixes" (lambda (n) (string-append "@" (repeat n "'"))))
(check-unterminated "a delimiter" (lambda (n) (string-append "@f|" (repeat n "!") "{a")))
(check-unterminated "a barred symbol" (lambda (n) (string-append "@|(|" (repeat n "a"))))
(check-unterminated "a string" (lambda (n) (string-append "@f{@\"" (repeat n "a"))))

(define sample
  (string-append
    "a @f[1 '(b . c) \"d\" @g{e}]{h {i} @\"j\"\n    @|k (l) |m|| n@;{o @p{q}}\n  @;r\n"
    "  @s|<{t @u |<@v{w} }>| @'x @`y[@,z] }\n@@a{b}[c]@{d}@[e]@(f)@#t{g}@||h"))

(test "every beginning and every end of a text reads or raises a lexical violation"
  (let ([n (string-length sample)])
    (define (check-text text)
      (for-each
        (lambda (read)
          (check-equal? #f
            (guard (c [(and (lexical-violation? c) (or (source-condition? c) (memq read plain))) #f]
                      [#t (list text c)])
              (read text)
              #f)))
        (append plain (list read-annotated read-inside-annotated))))
    (define plain (list read-code read-inside))
    (do ([i 0 (fx+ i 1)]) ((fx> i n))
      (check-text (substring sample 0 i))
      (check-text (substring sample i n)))))

(define-syntax with-threads
  (syntax-rules ()
    [(_ n thunk)
     (let ([results (make-vector n #f)] [mutex (make-mutex)] [done (make-condition)] [left n])
       (do ([i 0 (fx+ i 1)]) ((fx= i n))
         (fork-thread
           (lambda ()
             (let ([result (guard (c [#t (list 'raised c)]) (thunk i))])
               (with-mutex mutex
                 (vector-set! results i result)
                 (set! left (fx- left 1))
                 (when (fx= left 0) (condition-signal done)))))))
       (with-mutex mutex
         (let wait () (unless (fx= left 0) (condition-wait done mutex) (wait))))
       (vector->list results))]))

(test "threads share an at-syntax and a readtable"
  (let* ([readtable (at-syntax-readtable at default-readtable)]
         [texts (map (lambda (i) (repeat 200 (format "@f~a[~a]{a @g{~a}\n  b@|c d|} " i i i))) (iota 8))]
         [expected (map (lambda (text) (cons (read-code text) (ranges (read-inside-annotated text)))) texts)]
         [actual
          (with-threads 8
            (lambda (i)
              (let ([text (list-ref texts i)])
                (let loop ([k 1])
                  (let ([result (cons (read-code text readtable) (ranges (read-inside-annotated text)))])
                    (if (fx= k 20) result (loop (fx+ k 1))))))))])
    (check-equal? expected actual)))

(test "an error in one thread leaves the others reading"
  (let ([readtable (at-syntax-readtable at default-readtable)])
    (check-equal? '(error (f "a") error (f "a") error (f "a") error (f "a"))
      (with-threads 8
        (lambda (i)
          (let loop ([k 1])
            (let ([result (if (fxeven? i)
                              (outcome (lambda (text) (read-annotated text readtable)) "@f{@g[1 @h{a")
                              (car (read-code "@f{a}" readtable)))])
              (if (fx= k 2000) result (loop (fx+ k 1))))))))))
