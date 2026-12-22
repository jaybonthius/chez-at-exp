(library (pages text)
  (export text-begin)
  (import (chezscheme))
  (export (import (chezscheme)))

  (define-syntax text-begin
    (lambda (x)
      (syntax-case x ()
        [(k library-name form ...)
         (with-syntax ([doc (datum->syntax #'k 'doc)])
           #'(begin (export doc) (define doc (list form ...))))]))))
