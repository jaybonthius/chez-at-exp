(define-record-type at-syntax
  (nongenerative)
  (sealed #t)
  (fields char datum-readtable assemble)
  (protocol
    (lambda (new)
      (lambda (char datum-readtable assemble)
        (define who 'make-at-syntax)
        (unless (char? char) (assertion-violationf who "~s is not a character" char))
        (unless (procedure? datum-readtable)
          (assertion-violationf who "~s is not a procedure" datum-readtable))
        (unless (procedure? assemble)
          (assertion-violationf who "~s is not a procedure" assemble))
        (new char datum-readtable assemble)))))

(define (default-assemble command args body)
  (append (or command '()) (or args '()) (or body '())))

;; In R6RS mode Chez rejects a symbol that ends at one of these.
(define command-delimiters '(#\{ #\} #\' #\` #\,))

(define (at-syntax-grammar who at-syntax base)
  (define char (at-syntax-char at-syntax))
  (define (read-at r c start) (read-form r grammar start))
  (define readtable (readtable-extend-datum-start base char read-at))
  (define escape (readtable-extend-terminating readtable #\| read-bar-symbol))
  (define command
    (fold-left (lambda (rt c) (readtable-extend-terminating rt c reject-delimiter))
      escape
      command-delimiters))
  (define datum ((at-syntax-datum-readtable at-syntax) readtable))
  (define grammar
    (make-grammar char (at-syntax-assemble at-syntax) readtable command escape datum))
  (unless (readtable? datum)
    (assertion-violationf who "the datum-readtable procedure returned ~s, not a readtable" datum))
  grammar)

(define (check-at-syntax who x)
  (unless (at-syntax? x) (assertion-violationf who "~s is not an at-syntax" x)))

(define (check-readtable who x)
  (unless (readtable? x) (assertion-violationf who "~s is not a readtable" x)))

(define (at-syntax-readtable at-syntax readtable)
  (define who 'at-syntax-readtable)
  (check-at-syntax who at-syntax)
  (check-readtable who readtable)
  (grammar-readtable (at-syntax-grammar who at-syntax readtable)))

(define at-read-inside
  (case-lambda
    [(at-syntax port sfd) (at-read-inside at-syntax port sfd default-readtable)]
    [(at-syntax port sfd readtable)
     (define who 'at-read-inside)
     (check-at-syntax who at-syntax)
     (check-readtable who readtable)
     (let* ([g (at-syntax-grammar who at-syntax readtable)]
            [r (if sfd
                   (make-annotating-reader port sfd (grammar-readtable g) (read-mode chez))
                   (make-reader port (grammar-readtable g) (read-mode chez)))]
            [start (port-position port)]
            [items (read-text r g #f #f start)])
       (items->body r items start #t))]))
