;; Stopping at the first character that differs matters: a document chooses
;; the length of its delimiters, and may hold many characters that start one.
(define (skip-string? port s)
  (and (eqv? (peek-char port) (string-ref s 0))
       (let ([start (port-position port)])
         (let loop ([i 0])
           (cond
             [(fx= i (string-length s)) #t]
             [(eqv? (read-char port) (string-ref s i)) (loop (fx+ i 1))]
             [else (set-port-position! port start) #f])))))

(define (looking-at? port s)
  (and (eqv? (peek-char port) (string-ref s 0))
       (or (fx= (string-length s) 1)
           (let* ([start (port-position port)] [found? (skip-string? port s)])
             (set-port-position! port start)
             found?))))

(define (blank? c)
  (and (memv c '(#\space #\tab)) #t))

(define (skip-blanks port)
  (when (blank? (peek-char port))
    (read-char port)
    (skip-blanks port)))

;; Blanks before a line ending belong to it.
(define (skip-line-end? port)
  (let ([start (port-position port)])
    (skip-blanks port)
    (or (skip-string? port "\n")
        (skip-string? port "\r\n")
        (begin (set-port-position! port start) #f))))

(define (looking-at-line-end? port)
  (let* ([start (port-position port)] [found? (skip-line-end? port)])
    (set-port-position! port start)
    found?))

(define (next-column column c)
  (if (eqv? c #\tab)
      (fx* 8 (fx+ 1 (fxquotient column 8)))
      (fx+ column 1)))

(define (skip-indentation port)
  (let loop ([column 0])
    (let ([c (peek-char port)])
      (cond
        [(blank? c) (read-char port) (loop (next-column column c))]
        [else column]))))

;; Chez ports do not count columns, so the line is read again. A character is
;; at least one column wide, so limit characters back are enough; reading the
;; whole line for each body would take quadratic time on one long line.
(define (column-up-to port position limit)
  (define (line-start s)
    (let loop ([i (string-length s)])
      (cond
        [(fx= i 0) #f]
        [(memv (string-ref s (fx- i 1)) '(#\newline #\return)) i]
        [else (loop (fx- i 1))])))
  (define (width s start)
    (let loop ([i start] [column 0])
      (if (fx= i (string-length s))
          column
          (loop (fx+ i 1) (next-column column (string-ref s i))))))
  (let ([here (port-position port)] [from (max 0 (- position limit))])
    (set-port-position! port from)
    (let* ([s (get-string-n port (- position from))] [start (line-start s)])
      (set-port-position! port here)
      (if (or start (= from 0))
          (min limit (width s (or start 0)))
          limit))))
