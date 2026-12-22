(library (at-exp lang)
  (export language)
  (import (chezscheme) (lang language) (at-exp reader))

  (define at-syntax (make-at-syntax #\@ values default-assemble))

  (define language
    (make-meta-language (lambda (readtable) (at-syntax-readtable at-syntax readtable)))))
