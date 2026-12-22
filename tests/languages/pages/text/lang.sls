(library (pages text lang)
  (export language)
  (import (chezscheme) (lang language) (at-exp reader))

  (define at-syntax (make-at-syntax #\x25CA values default-assemble))

  (define language
    (make-parser-language
      (lambda (port sfd) (at-read-inside at-syntax port sfd))
      '((pages text))
      'text-begin)))
