#!chezscheme
(import (chezscheme) (test) (at-exp reader) (lang reader) (reading))

(define (check-code text expected)
  (define readtable (at-syntax-readtable at racket-readtable))
  (check-equal? expected (read-code text readtable))
  (check-equal? expected (map annotation-stripped (read-annotated text readtable))))

(define (check-inside text expected)
  (check-equal? expected (read-inside text racket-readtable))
  (check-equal? expected (map annotation-stripped (read-inside-annotated text racket-readtable))))

(define (check-error text start end)
  (define readtable (at-syntax-readtable at racket-readtable))
  (check-equal? (list 'error start end) (error-range (lambda () (read-annotated text readtable))))
  (check-raises lexical-violation? (read-code text readtable)))

(define (check-item kind text . expected)
  (test (format "~s" text)
    (case kind
      [(code) (check-code text expected)]
      [(inside) (check-inside text expected)]
      [(error) (apply check-error text expected)])))

(for-each
  (lambda (item)
    (test (car item)
      (for-each (lambda (example) (apply check-item example)) (cdr item))))
  (read-file "tests/contract.ss"))

(define cases (read-file "tests/cases.ss"))

(test "the Scribble tests' datum, inside and error cases are present"
  (check-equal? 202 (length cases)))

(for-each
  (lambda (c)
    (let-values ([(kind char text expected) (apply values c)])
      (define at (make-at-syntax char values default-assemble))
      (define readtable (at-syntax-readtable at racket-readtable))
      (test (format "Scribble's test of ~s with ~a" text char)
        (case kind
          [(code) (check-equal? expected (read-code text readtable))]
          [(inside)
           (check-equal? expected (at-read-inside at (open-input-string text) #f racket-readtable))]
          [(error)
           (check-equal? expected
             (cadr (error-range (lambda () (read-annotated text readtable)))))]))))
  cases)
