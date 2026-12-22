#!chezscheme
(import (chezscheme) (reading))

(define shown-per-group 10)

(define counts (make-hashtable equal-hash equal?))
(define shown (make-eq-hashtable))

(define (tally! table key)
  (hashtable-update! table key add1 0))

(define (error-in nodes)
  (and (pair? nodes)
       (let ([last (car (last-pair nodes))]) (and (error-node? last) last))))

(define (outcome mine racket)
  (cond
    [(same-nodes? mine racket) (if (error-in racket) "same error" "same")]
    [(and (error-in mine) (error-in racket)) "different error"]
    [(error-in mine) "only chez-at-exp rejects"]
    [(error-in racket) "only Racket rejects"]
    [else "different"]))

(define (first-difference mine racket)
  (define (inside mine racket)
    (if (and (not (error-node? mine)) (not (error-node? racket))
             (eqv? (car mine) (car racket)) (eqv? (cadr mine) (cadr racket))
             (eq? (caddr mine) 'list) (eq? (caddr racket) 'list))
        (first-difference (cadddr mine) (cadddr racket))
        (list mine racket)))
  (cond
    [(and (pair? mine) (pair? racket) (pair? (car mine)) (pair? (car racket)))
     (if (same-nodes? (list (car mine)) (list (car racket)))
         (first-difference (cdr mine) (cdr racket))
         (inside (car mine) (car racket)))]
    [else (list mine racket)]))

(define (compare! group name kind char text racket)
  (let* ([mine (read-nodes kind char text)] [result (outcome mine racket)])
    (tally! counts (cons group result))
    (unless (or (same-nodes? mine racket) (= (hashtable-ref shown group 0) shown-per-group))
      (tally! shown group)
      (let ([difference (first-difference mine racket)])
        (parameterize ([print-length 12] [print-level 8])
          (printf "~a ~a: ~a\n" group name result)
          (when (< (string-length text) 200) (printf "  text        ~s\n" text))
          (printf "  chez-at-exp ~s\n  Racket      ~s\n" (car difference) (cadr difference)))))))

(for-each (lambda (row) (apply compare! row)) (read-file (car (command-line-arguments))))

(define results
  (sort (lambda (a b) (string<? (format "~a ~a" (caar a) (cdar a)) (format "~a ~a" (caar b) (cdar b))))
    (vector->list (hashtable-cells counts))))

(for-each (lambda (cell) (printf "~a, ~a: ~a\n" (caar cell) (cdar cell) (cdr cell))) results)

;; The two readers read some datums differently, which the lexical texts are
;; made of and a document may hold.
(exit
  (if (for-all
        (lambda (cell)
          (or (memq (caar cell) '(lexical documents))
              (member (cdar cell) '("same" "same error"))))
        results)
      0
      1))
