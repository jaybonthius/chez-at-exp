#!chezscheme
(import (chezscheme) (test) (lang loader))

(define objects "build/languages")

(define (delete-tree path)
  (when (file-exists? path)
    (if (file-directory? path)
        (begin
          (for-each (lambda (name) (delete-tree (string-append path "/" name))) (directory-list path))
          (delete-directory path #t))
        (delete-file path #t))))

;; The pages' objects record the libraries they were built against, which
;; differ between optimize levels.
(delete-tree objects)
(library-directories (cons (cons "tests/languages" objects) (library-directories)))
(compile-file-message #f)
(install-loader!)

(test "#!at-exp before a language reads at-forms in its library"
  (check-equal? '((42 "hello") "Hello, Ann's editor" 42 (p (class "a") "one" "\n" "two"))
    (eval '(list answer (greet "Ann") doubled quoted)
      (environment '(chezscheme) '(pages greeting)))))

(test "at-read-inside is the reader of a language whose files are text"
  (check-equal? '("\n" "Two is " 2 ", " "a {b}\nc" "." "\n")
    (eval 'doc (environment '(pages note)))))
