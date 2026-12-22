(define-record-type text
  (nongenerative)
  (sealed #t)
  (fields start end pieces))

(define-record-type line-break
  (nongenerative)
  (sealed #t)
  (fields start end column))

;; Racket does not merge the strings on the two sides of @|...|, even when it
;; is empty.
(define-record-type barrier
  (nongenerative)
  (sealed #t))

(define (add-text items s start end)
  (if (and (pair? items) (text? (car items)))
      (let ([before (car items)])
        (cons (make-text (text-start before) end (cons s (text-pieces before))) (cdr items)))
      (cons (make-text start end (list s)) items)))

(define (add-datum items x start end)
  (let ([datum (if (annotation? x) (annotation-stripped x) x)])
    (cond
      [(not (string? datum)) (cons x items)]
      [(annotation? x)
       (let ([source (annotation-source x)] [merged? (and (pair? items) (text? (car items)))])
         (add-text items datum (source-object-bfp source) (if merged? end (source-object-efp source))))]
      [else (add-text items datum start end)])))

(define (located-string r s start end)
  (let ([sfd (reader-sfd r)])
    (if sfd
        (make-annotation s ((current-make-source-object) sfd start end) s)
        s)))

(define (items->body r items start inside?)
  (define (newline-string item)
    (located-string r "\n" (line-break-start item) (line-break-end item)))
  (define (spaces item n)
    (located-string r (make-string n #\space) (line-break-start item) (line-break-end item)))
  ;; A blank line has no indentation, nor does the line of the closing brace.
  (define (indented? following)
    (case following
      [(end) inside?]
      [(line-break) #f]
      [else #t]))
  (define (kind item) (if (line-break? item) 'line-break 'other))
  (define (margin)
    (let loop ([items items] [following 'end] [margin #f])
      (cond
        [(pair? items)
         (let ([item (car items)])
           (loop (cdr items) (kind item)
             (if (and (line-break? item) (indented? following))
                 (min (line-break-column item) (or margin (line-break-column item)))
                 margin)))]
        [(or (not margin) (= margin 0) (eq? following 'line-break)) margin]
        [else (column-up-to (reader-port r) start margin)])))
  (define (lines margin)
    (let loop ([items items] [following 'end] [body '()])
      (if (null? items)
          body
          (let ([item (car items)] [earlier (cdr items)])
            (loop earlier (kind item)
              (cond
                [(line-break? item)
                 (let ([body (if (and (indented? following) (> (line-break-column item) margin))
                                 (cons (spaces item (- (line-break-column item) margin)) body)
                                 body)])
                   (if (and (not inside?) (or (eq? following 'end) (null? earlier)))
                       body
                       (cons (newline-string item) body)))]
                [(text? item)
                 (cons (located-string r (apply string-append (reverse (text-pieces item)))
                         (text-start item) (text-end item))
                       body)]
                [(barrier? item) body]
                [else (cons item body)]))))))
  (if (for-all line-break? items)
      (map newline-string (reverse items))
      (lines (margin))))
