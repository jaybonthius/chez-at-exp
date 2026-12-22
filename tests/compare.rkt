#lang racket/base
(require racket/file racket/list racket/string scribble/reader)

(define-values (mode random-count seed extension documents)
  (let ([arguments (vector->list (current-command-line-arguments))])
    (values (first arguments) (string->number (second arguments)) (string->number (third arguments))
            (fourth arguments) (drop arguments 4))))

(port-count-lines-enabled #t)

;; Racket counts a carriage return and its newline as one position.
(define (offsets text)
  (define n (string-length text))
  (define result (make-vector (+ n 1) n))
  (let loop ([i 0] [position 0])
    (when (< i n)
      (vector-set! result position i)
      (define pair?
        (and (< (+ i 1) n) (char=? (string-ref text i) #\return) (char=? (string-ref text (+ i 1)) #\newline)))
      (loop (+ i (if pair? 2 1)) (+ position 1))))
  result)

(define (atom x)
  (cond
    [(or (string? x) (number? x) (boolean? x)) x]
    [(symbol? x) (list 'symbol (symbol->string x))]
    [(keyword? x) (list 'keyword (keyword->string x))]
    [(char? x) (list 'char (char->integer x))]
    [else (list 'other (format "~s" x))]))

(define ((node text offsets) x)
  (define (offset position) (vector-ref offsets (- position 1)))
  (define e (syntax-e x))
  (define start (syntax-position x))
  ;; In an escape Racket gives |λ| the length of its UTF-8, not of its text.
  (define end
    (let* ([barred (and (symbol? e) (format "|~a|" e))]
           [barred-end (and barred (+ (offset start) (string-length barred)))])
      (if (and barred
               (= (syntax-span x) (bytes-length (string->bytes/utf-8 barred)))
               (<= barred-end (string-length text))
               (string=? barred (substring text (offset start) barred-end)))
          barred-end
          (offset (+ start (syntax-span x))))))
  (define (elements x)
    (cond
      [(pair? x) (cons ((node text offsets) (car x)) (elements (cdr x)))]
      [(null? x) '()]
      [else (list 'dot ((node text offsets) x))]))
  (list* (offset start) end
         (cond
           [(or (pair? e) (null? e)) (list 'list (elements e))]
           [else (list 'atom (atom (if (vector? e) (syntax->datum x) e)))])))

(define (error-node? x) (eq? (car x) 'error))

(define (read-nodes kind char text)
  (define table (offsets text))
  (define in (open-input-string text))
  (define read-one (make-at-reader #:command-char char #:inside? (eq? kind 'inside)))
  (define (error-node e)
    (define position (srcloc-position (car (exn:fail:read-srclocs e))))
    (list 'error (and position (vector-ref table (- position 1)))))
  (if (eq? kind 'inside)
      (with-handlers ([exn:fail:read? (lambda (e) (list (error-node e)))])
        (map (node text table) (syntax->list (read-one 'text in))))
      (let loop ([nodes '()])
        (define next
          (with-handlers ([exn:fail:read? error-node])
            (let ([x (read-one 'text in)])
              (if (eof-object? x) #f ((node text table) x)))))
        (cond
          [(not next) (reverse nodes)]
          [(error-node? next) (reverse (cons next nodes))]
          [else (loop (cons next nodes))]))))

;; Racket and Chez spell control characters in strings differently.
(define (write-datum x)
  (cond
    [(string? x)
     (write-char #\")
     (for ([c x])
       (cond
         [(memv c '(#\" #\\)) (write-char #\\) (write-char c)]
         [(or (char<? c #\space) (char<=? #\rubout c #\u9F) (memv c '(#\u2028 #\u2029)))
          (printf "\\x~a;" (number->string (char->integer c) 16))]
         [else (write-char c)]))
     (write-char #\")]
    [(pair? x)
     (write-char #\()
     (write-datum (car x))
     (for ([e (cdr x)]) (write-char #\space) (write-datum e))
     (write-char #\))]
    [(char? x) (printf "#\\x~a" (number->string (char->integer x) 16))]
    [else (write x)]))

(define (write-row group name kind char text nodes)
  (write-datum (list group name kind char text nodes))
  (newline))

(define (write-reading group name kind char text)
  (write-row group name kind char text (read-nodes kind char text)))

(define (reading-kind kind) (if (eq? kind 'inside) 'inside 'code))

(for* ([item (file->list "tests/contract.ss")] [example (cdr item)])
  (write-reading 'contract (car item) (reading-kind (first example)) #\@ (second example)))
(for ([c (file->list "tests/cases.ss")] [i (in-naturals 1)])
  (write-reading 'scribble i (reading-kind (first c)) (second c) (third c)))
(for ([text (file->list "tests/examples.ss")] [i (in-naturals 1)])
  (write-reading 'documentation i 'code #\@ text))

(define pieces
  '("@" "{" "}" "|" "[" "]" "(" ")" "'" "`" "," ";" " " " " "  " "\n" "\n" "\n  " "\n    " "\t" "\r\n"
    "a" "b" " 1 " "<" "!" "\u03BB" "\U1F642" "@f{" "@f{" "@f{" "@g[" "@f|{" "}|" "|{" "|@" "@||" "@|" "|<<{" "}>>|"
    "@;" "@;{" "@\"x\"" "@'" "@,@" "}" "}" "}" "]" "@(" "@a" "@f|<<{" " @|a b|" "@f[#:k " "@f|}{" "|}{" "}{|"))

;; What Racket and Chez read differently outside at-expressions.
(define lexical-pieces (append pieces '("\r" "#;" "#|" "|#" "#" "\\" "." "@#`" "\"" "1")))

(define (random-text pieces)
  (define text
    (string-append* (for/list ([_ (+ 1 (random 14))]) (list-ref pieces (random (length pieces))))))
  (if (zero? (random 2)) text (string-append "@f{" text "}")))

(define (random-kind) (if (zero? (random 2)) 'code 'inside))

(random-seed seed)

(define (compare-random group pieces)
  (for ([i random-count])
    (define kind (random-kind))
    (write-reading group i kind #\@ (random-text pieces))))

;; Most random texts are errors, so as many of each are recorded.
(define (record-random)
  (let loop ([i 0] [valid 0] [invalid 0])
    (when (or (< valid random-count) (< invalid random-count))
      (define kind (random-kind))
      (define text (random-text pieces))
      (define nodes (read-nodes kind #\@ text))
      (define error? (and (pair? nodes) (error-node? (last nodes))))
      (define wanted?
        (if error? (< invalid random-count) (and (pair? nodes) (< valid random-count))))
      (when wanted? (write-row 'random i kind #\@ text nodes))
      (loop (+ i 1)
            (if (and wanted? (not error?)) (+ valid 1) valid)
            (if (and wanted? error?) (+ invalid 1) invalid)))))

(case mode
  [("record") (record-random)]
  [("compare")
   (compare-random 'random pieces)
   (compare-random 'lexical lexical-pieces)])

(for* ([folder documents]
       [path (sort (map path->string (find-files file-exists? folder)) string<?)]
       #:when (string-suffix? path (string-append "." extension)))
  (write-reading 'documents path 'inside #\u25CA (file->string path)))
