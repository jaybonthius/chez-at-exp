#!chezscheme
(import (chezscheme) (test) (reading))

(define recorded (read-file "tests/recorded.ss"))

(test "Racket's results are recorded"
  (check (> (length recorded) 1000)))

(for-each
  (lambda (row)
    (let-values ([(group name kind char text racket) (apply values row)])
      (test (format "~a ~a: ~s" group name text)
        (check-compare (lambda (racket mine) (same-nodes? mine racket)) racket
          (read-nodes kind char text)))))
  recorded)
