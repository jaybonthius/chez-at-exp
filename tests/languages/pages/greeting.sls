#!at-exp lang/chez
(library (pages greeting)
  (export answer greet doubled quoted)
  (import (chezscheme))
  (define answer @list[42]{hello})
  (define (editor) "editor")
  (define (greet name)
    @string-append{Hello, @|name|'s @editor[]@;nothing
      })
  (define doubled @(lambda (x) (* x 2))[21])
  (define quoted @'p[(class "a")]{one
                                  two}))
