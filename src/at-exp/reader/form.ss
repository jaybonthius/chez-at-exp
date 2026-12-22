(define-record-type grammar
  (nongenerative)
  (sealed #t)
  (fields char assemble readtable command-readtable escape-readtable datum-readtable))

(define (delimiter-char? c)
  (and (char? c)
       (char<? c #\delete)
       (not (char-alphabetic? c))
       (not (char-numeric? c))
       (not (memv c '(#\space #\tab #\newline #\return #\page #\@)))))

(define (read-opening port)
  (case (peek-char port)
    [(#\{) (read-char port) "{"]
    [(#\|)
     (let ([start (port-position port)])
       (let loop ([chars '()])
         (let ([c (read-char port)])
           (cond
             [(eqv? c #\{) (list->string (reverse (cons c chars)))]
             [(delimiter-char? c) (loop (cons c chars))]
             [else (set-port-position! port start) #f]))))]
    [else #f]))

(define (closing-for opening)
  (define (mirror c)
    (case c
      [(#\() #\)] [(#\)) #\(]
      [(#\[) #\]] [(#\]) #\[]
      [(#\{) #\}] [(#\}) #\{]
      [(#\<) #\>] [(#\>) #\<]
      [else c]))
  (list->string (map mirror (reverse (string->list opening)))))

(define (last-brace s)
  (let loop ([i (fx- (string-length s) 1)])
    (cond
      [(fx< i 0) #f]
      [(char=? (string-ref s i) #\}) i]
      [else (loop (fx- i 1))])))

(define (string-prefix? prefix s)
  (let ([n (string-length prefix)])
    (and (fx<= n (string-length s)) (string=? prefix (substring s 0 n)))))

;; reader-read-list takes no readtable, and reader-read applies the one it is
;; given to the outer datum and to those inside it, so the one handler of c
;; must tell the outer datum from the others.
(define (read-through r readtable c handler)
  (define outer? #t)
  (define (handle r c start)
    (cond
      [outer? (set! outer? #f) (handler r c start)]
      [(readtable-handler readtable c) => (lambda (handler) (handler r c start))]
      [else
       (set-port-position! (reader-port r) start)
       (reader-read r readtable)]))
  (reader-read r (readtable-extend-datum-start readtable c handle)))

;; A top-level read resolves graph marks in the annotation it returns. Inside
;; another datum that annotation may be pending, and then its elements are the
;; ones the handler saw; without annotations the marks are resolved in place.
(define (read-sequence r readtable open close)
  (let* ([elements '()]
         [x (read-through r readtable open
              (lambda (r c start)
                (set! elements (reader-read-list r close))
                elements))])
    (if (annotation? x) (annotation-expression x) elements)))

(define (read-arguments r g)
  (and (eqv? (peek-char (reader-port r)) #\[)
       (read-sequence r (grammar-datum-readtable g) #\[ #\])))

(define (read-escape r g)
  (read-sequence r (grammar-escape-readtable g) #\| #\|))

(define (read-text r g opening closing form-start)
  (define port (reader-port r))
  (define prefix
    (if opening (substring opening 0 (fx- (string-length opening) 1)) ""))
  (define command (string-append prefix (string (grammar-char g))))
  (define (reversed s) (reverse (string->list s)))
  (define reversed-prefix (reversed prefix))
  ;; A delimiter that holds a } has a closing that may begin inside an opening
  ;; or a command, as }{| does in |}{|, and the one that begins first counts.
  ;; A closing holds one }, so it can only begin at the last } of the other.
  (define reversed-overlaps
    (if closing
        (fold-right
          (lambda (token overlaps)
            (let ([i (last-brace token)])
              (if (and i (fx> i 0) (string-prefix? (substring token i (string-length token)) closing))
                  (cons (reversed (substring token 0 i)) overlaps)
                  overlaps)))
          '()
          (list command opening))
        '()))
  (define (without chars reversed-token)
    (cond
      [(null? reversed-token) chars]
      [(and (pair? chars) (char=? (car chars) (car reversed-token)))
       (without (cdr chars) (cdr reversed-token))]
      [else #f]))
  ;; Each choice here avoids quadratic time. A blank that did not start a line
  ;; ending is not followed by one, so only the first of several is tried. A
  ;; prefix may be a long run of bars, and so may the text, so it is looked
  ;; for backwards from the character that ends an opening or a command.
  (define (read-run)
    (define start (port-position port))
    (define (finish chars) (list->string (reverse chars)))
    (define (finish-before chars)
      (set-port-position! port start)
      (get-string-n port (length chars)))
    (let loop ([chars (list (read-char port))])
      (let ([c (peek-char port)])
        (cond
          [(or (eof-object? c)
               (and (not (blank? (car chars))) (looking-at-line-end? port)))
           (finish chars)]
          [(and closing (looking-at? port closing))
           (cond
             [(exists (lambda (overlap) (without chars overlap)) reversed-overlaps) => finish-before]
             [else (finish chars)])]
          [(and (or (and opening (char=? c #\{)) (char=? c (grammar-char g)))
                (without chars reversed-prefix))
           => finish-before]
          [else (loop (cons (read-char port) chars))]))))
  (define (read-markup items)
    (let ([start (port-position port)])
      (case (peek-second port)
        [(#\|)
         (read-char port)
         (cons (make-barrier) (append (reverse (read-escape r g)) items))]
        [(#\;)
         (read-char port)
         (skip-comment r g start)
         items]
        [else
         (let ([x (reader-read r)])
           (add-datum items x start (port-position port)))])))
  (let loop ([depth 0] [items '()])
    (let ([start (port-position port)])
      (define (add s) (add-text items s start (port-position port)))
      (cond
        [(and opening (skip-string? port opening)) (loop (fx+ depth 1) (add opening))]
        [(and closing (skip-string? port closing))
         (if (fx= depth 0) items (loop (fx- depth 1) (add closing)))]
        [(skip-line-end? port)
         (let ([column (skip-indentation port)])
           (loop depth (cons (make-line-break start (port-position port) column) items)))]
        [(looking-at? port command)
         (get-string-n port (string-length prefix))
         (loop depth (read-markup items))]
        [(eof-object? (peek-char port))
         (when closing (reader-error r form-start "missing closing ~a" closing))
         items]
        [else (loop depth (add (read-run)))]))))

(define (read-body r g form-start)
  (let ([opening (read-opening (reader-port r))])
    (and opening
         (let* ([start (port-position (reader-port r))]
                [items (read-text r g opening (closing-for opening) form-start)])
           (items->body r items start #f)))))

(define (skip-comment r g start)
  (define port (reader-port r))
  (read-char port)
  (unless (read-body r g start)
    (get-line port)
    (skip-blanks port)))

(define (reject-space r g start)
  (define port (reader-port r))
  (when (memv (peek-char port) '(#\space #\tab #\newline #\return #\page))
    (read-char port)
    (reader-error r start "unexpected whitespace after ~a" (grammar-char g))))

(define prefix-names
  '(("'" . quote) ("`" . quasiquote) (",@" . unquote-splicing) ("," . unquote)
    ("#'" . syntax) ("#`" . quasisyntax) ("#,@" . unsyntax-splicing) ("#," . unsyntax)))

(define (read-prefixes r g start)
  (define port (reader-port r))
  (let loop ([prefixes '()])
    (reject-space r g start)
    (let* ([prefix-start (port-position port)]
           [prefix (find (lambda (prefix) (skip-string? port (car prefix))) prefix-names)])
      (if prefix
          (loop (cons (reader-annotate r (cdr prefix) prefix-start) prefixes))
          prefixes))))

(define (starts-token? port readtable)
  (case (peek-char port)
    [(#\( #\[) #f]
    [(#\#)
     (let ([next (peek-second port)])
       (and (char? next)
            (not (readtable-dispatch-handler readtable next))
            (memv next (string->list "tTfFeEiIxXoObBdD\\%:"))
            #t))]
    [else #t]))

;; The command readtable governs the command itself, and the readtable in
;; effect around the form governs the datums inside it, so @(f |a b|) reads
;; |a b| as the enclosing code does.
(define (read-command r g start)
  (define port (reader-port r))
  (define surrounding (reader-readtable r))
  (define command (grammar-command-readtable g))
  (define c (peek-char port))
  (define (reject-comment)
    (reader-error r start "expected a command after ~a, not a comment" (grammar-char g)))
  (when (eof-object? c)
    (reader-error r start "missing command after ~a" (grammar-char g)))
  (when (or (eqv? c #\;) (looking-at? port "#;") (looking-at? port "#|"))
    (reject-comment))
  (let ([x (cond
             ;; read-through copies a readtable, kilobytes for each level of
             ;; nested commands. A comment needs it, to be told from a command.
             [(and (eqv? c (grammar-char g))
                   (eq? (readtable-handler surrounding c) (readtable-handler command c))
                   (not (looking-at? port (string c #\;))))
              (reader-read r)]
             [(readtable-handler command c)
              => (lambda (handler)
                   (read-through r surrounding c
                     (lambda (r c c-start)
                       (let ([x (handler r c c-start)])
                         (when (eq? x reader-comment) (reject-comment))
                         x))))]
             [(starts-token? port surrounding) (reader-read r command)]
             [else (reader-read r)])])
    (when (eof-object? x)
      (reader-error r start "missing command after ~a" (grammar-char g)))
    x))

(define (read-single-escape r g)
  (let* ([start (port-position (reader-port r))] [elements (read-escape r g)])
    (unless (and (pair? elements) (null? (cdr elements)))
      (reader-error r start "expected exactly one expression in ~a|...|" (grammar-char g)))
    (car elements)))

(define (read-unprefixed-form r g start)
  (define port (reader-port r))
  (define (assemble command args body)
    (reader-annotate r ((grammar-assemble g) command args body) start))
  (cond
    [(read-body r g start) => (lambda (body) (assemble #f #f body))]
    [(read-arguments r g) => (lambda (args) (assemble #f args (read-body r g start)))]
    [(eqv? (peek-char port) #\|) (read-single-escape r g)]
    [else
     (let* ([command (read-command r g start)]
            [args (read-arguments r g)]
            [body (read-body r g start)])
       (if (or args body) (assemble (list command) args body) command))]))

(define (read-form r g start)
  (cond
    [(eqv? (peek-char (reader-port r)) #\;)
     (skip-comment r g start)
     reader-comment]
    [else
     (let* ([prefixes (read-prefixes r g start)] [form (read-unprefixed-form r g start)])
       (if (null? prefixes)
           form
           (reader-annotate r
             (fold-left (lambda (x prefix) (list prefix x)) form prefixes)
             start)))]))

(define (read-bar-symbol r c start)
  (define port (reader-port r))
  (let loop ([chars '()])
    (let ([c (read-char port)])
      (cond
        [(eof-object? c) (reader-error r start "missing closing |")]
        [(char=? c #\|) (string->symbol (list->string (reverse chars)))]
        [else (loop (cons c chars))]))))

(define (reject-delimiter r c start)
  (reader-error r start "unexpected ~a" c))
