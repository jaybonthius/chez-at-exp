#!chezscheme
(library (reading)
  (export at sfd racket-readtable
    read-code read-annotated read-inside read-inside-annotated
    ranges error-range
    read-nodes same-nodes? error-node?
    read-file)
  (import (chezscheme) (lang reader) (at-exp reader))

  (define at (make-at-syntax #\@ values default-assemble))

  (define sfd (make-source-file-descriptor "text" (open-bytevector-input-port (bytevector))))

  (define at-readtable (at-syntax-readtable at default-readtable))

  (define read-code
    (case-lambda
      [(text) (read-code text at-readtable)]
      [(text readtable) (read-all (make-reader (open-input-string text) readtable (read-mode chez)))]))

  (define read-annotated
    (case-lambda
      [(text) (read-annotated text at-readtable)]
      [(text readtable)
       (read-all (make-annotating-reader (open-input-string text) sfd readtable (read-mode chez)))]))

  (define read-inside
    (case-lambda
      [(text) (read-inside text default-readtable)]
      [(text readtable) (at-read-inside at (open-input-string text) #f readtable)]))

  (define read-inside-annotated
    (case-lambda
      [(text) (read-inside-annotated text default-readtable)]
      [(text readtable) (at-read-inside at (open-input-string text) sfd readtable)]))

  ;; (start end datum) for an atom, (start end (element ...)) for a list.
  (define (ranges x)
    (cond
      [(annotation? x)
       (let ([source (annotation-source x)])
         (list (source-object-bfp source) (source-object-efp source)
           (ranges (annotation-expression x))))]
      [(pair? x) (cons (ranges (car x)) (ranges (cdr x)))]
      [else x]))

  (define (error-range thunk)
    (guard (c [(and (lexical-violation? c) (source-condition? c))
               (let ([source (annotation-source (source-condition-form c))])
                 (list 'error (source-object-bfp source) (source-object-efp source)))])
      (thunk)))

  ;; Racket reads {a} as a list and #:a as a keyword, which Chez does not have.
  (define racket-readtable
    (readtable-extend-dispatch
      (readtable-extend-terminating
        (readtable-extend-terminating default-readtable #\{
          (lambda (r c start) (reader-read-list r #\})))
        #\}
        (lambda (r c start) (reader-error r start "unexpected }")))
      #\:
      (lambda (r c start)
        (let ([name (reader-read r)])
          (list 'keyword
            (symbol->string (if (annotation? name) (annotation-stripped name) name)))))))

  (define (atom x)
    (cond
      [(or (string? x) (number? x) (boolean? x) (null? x)) x]
      [(symbol? x) (list 'symbol (symbol->string x))]
      [(char? x) (list 'char (char->integer x))]
      [else (list 'other (format "~s" x))]))

  (define (keyword-form? x)
    (and (pair? x) (eq? (car x) 'keyword) (pair? (cdr x)) (string? (cadr x)) (null? (cddr x))))

  (define (node x)
    (define (elements x)
      (cond
        [(pair? x) (cons (node (car x)) (elements (cdr x)))]
        [(null? x) '()]
        [else (list 'dot (node x))]))
    (let-values ([(start end e stripped)
                  (if (annotation? x)
                      (let ([source (annotation-source x)])
                        (values (source-object-bfp source) (source-object-efp source)
                          (annotation-expression x) (annotation-stripped x)))
                      (values #f #f x x))])
      (cons* start end
        (cond
          [(keyword-form? stripped) (list 'atom stripped)]
          [(or (pair? e) (null? e)) (list 'list (elements e))]
          [(vector? e) (list 'atom (atom stripped))]
          [else (list 'atom (atom e))]))))

  (define (error-node? x) (eq? (car x) 'error))

  ;; Chez reports a list closed by the wrong bracket where it ends, Racket at
  ;; that bracket.
  (define (wrong-bracket? c)
    (and (member (condition-message c)
           '("bracketed list terminated by parenthesis" "parenthesized list terminated by bracket"))
         #t))

  ;; Chez's own reader reads #[...], and its errors carry no source.
  (define (error-node c)
    (if (source-condition? c)
        (let ([start (source-object-bfp (annotation-source (source-condition-form c)))])
          (list 'error (if (wrong-bracket? c) (- start 1) start)))
        (list 'error #f)))

  ;; What tests/compare.rkt writes of Racket's reader: (start end atom value)
  ;; or (start end list (node ...)) for a datum, and (error start).
  (define (read-nodes kind char text)
    (define at (make-at-syntax char values default-assemble))
    (define port (open-input-string text))
    (if (eq? kind 'inside)
        (guard (c [(lexical-violation? c) (list (error-node c))])
          (map node (at-read-inside at port sfd racket-readtable)))
        (let ([r (make-annotating-reader port sfd (at-syntax-readtable at racket-readtable)
                   (read-mode chez))])
          (let loop ([nodes '()])
            (let ([next (guard (c [(lexical-violation? c) (error-node c)])
                          (let ([x (reader-read r)])
                            (if (eof-object? x) #f (node x))))])
              (cond
                [(not next) (reverse nodes)]
                [(error-node? next) (reverse (cons next nodes))]
                [else (loop (cons next nodes))]))))))

  (define (same-node? mine racket)
    ;; Chez's reader gives the quote of an abbreviation no source.
    (define (same-range?)
      (or (and (not (car mine))
               (member (cadddr mine)
                 '((symbol "quote") (symbol "quasiquote") (symbol "unquote")
                   (symbol "unquote-splicing") (symbol "syntax") (symbol "quasisyntax")
                   (symbol "unsyntax") (symbol "unsyntax-splicing"))))
          (and (eqv? (car mine) (car racket)) (eqv? (cadr mine) (cadr racket)))))
    (define (same-elements? mine racket)
      (cond
        [(and (pair? mine) (pair? racket))
         (if (or (eq? (car mine) 'dot) (eq? (car racket) 'dot))
             (and (eq? (car mine) (car racket)) (same-node? (cadr mine) (cadr racket)))
             (and (same-node? (car mine) (car racket)) (same-elements? (cdr mine) (cdr racket))))]
        [else (eq? mine racket)]))
    (if (or (error-node? mine) (error-node? racket))
        (equal? mine racket)
        (and (same-range?)
             (eq? (caddr mine) (caddr racket))
             (if (eq? (caddr mine) 'atom)
                 (equal? (cadddr mine) (cadddr racket))
                 (same-elements? (cadddr mine) (cadddr racket))))))

  (define (same-nodes? mine racket)
    (and (= (length mine) (length racket)) (for-all same-node? mine racket)))

  (define (read-file path)
    (call-with-input-file path
      (lambda (port)
        (let loop ([data '()])
          (let ([x (read port)])
            (if (eof-object? x) (reverse data) (loop (cons x data)))))))))
