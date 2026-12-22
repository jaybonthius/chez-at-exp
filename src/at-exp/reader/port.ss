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

;; Peeking may refill a file port's buffer, after which Chez cannot unread the
;; character before it.
(define (peek-second port)
  (let ([start (port-position port)])
    (read-char port)
    (let ([c (peek-char port)])
      (set-port-position! port start)
      c)))

(define (blank? c)
  (and (memv c '(#\space #\tab)) #t))

(define (skip-blanks port)
  (when (blank? (peek-char port))
    (read-char port)
    (skip-blanks port)))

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

;; Chez ports do not count columns, so the line is read again, but only as far
;; back as limit columns can reach: reading all of a long line for each body
;; would take quadratic time. A file port's positions are bytes. A character
;; takes at most four, and going back a multiple of four keeps to the two-byte
;; units of UTF-16. The first character may still be cut, which a transcoder
;; that raises refuses to decode, so the reading starts further back.
(define (column-up-to port position limit)
  (define (column-from from)
    (set-port-position! port from)
    (let loop ([column 0] [line-start? (= from 0)])
      (if (< (port-position port) position)
          (let ([c (read-char port)])
            (if (memv c '(#\newline #\return))
                (loop 0 #t)
                (loop (next-column column c) line-start?)))
          (if line-start? (min limit column) limit))))
  (let* ([here (port-position port)]
         [column (let try ([distance (* 4 limit)])
                   (let ([from (max 0 (- position distance))])
                     (or (guard (c [(and (i/o-decoding-error? c) (> from 0)) #f])
                           (column-from from))
                         (try (* 2 distance)))))])
    (set-port-position! port here)
    column))
