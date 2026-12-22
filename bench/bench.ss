(define arguments (command-line-arguments))
(define scheme (car arguments))
(define lang-dir (cadr arguments))

;; Each level runs in a process of its own, as optimize-level applies to the
;; libraries a process compiles.
(define (measure level)
  (let-values ([(to-stdin from-stdout from-stderr pid)
                (open-process-ports
                  (format "~a -q --script bench/measure.ss ~a '~a'" scheme level lang-dir)
                  (buffer-mode block) (native-transcoder))])
    (close-port to-stdin)
    (let loop ([rows '()])
      (let ([row (read from-stdout)])
        (if (eof-object? row)
            (let ([errors (get-string-all from-stderr)])
              (unless (eof-object? errors) (display errors (current-error-port)))
              (reverse rows))
            (loop (cons row rows)))))))

(define o2 (measure 2))
(define o3 (measure 3))

(when (or (null? o2) (not (= (length o2) (length o3))))
  (errorf 'bench "a measuring process failed"))

(printf "| 1 MB of | read as | o2 median ms | o3 median ms | allocated MB |\n")
(printf "|---|---|--:|--:|--:|\n")
(for-each
  (lambda (a b)
    (let-values ([(text kind milliseconds megabytes) (apply values a)])
      (printf "| ~a | ~a | ~,1f | ~,1f | ~,1f |\n" text kind milliseconds (caddr b) megabytes)))
  o2 o3)
