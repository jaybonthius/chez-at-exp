(define arguments (command-line-arguments))
(define level (string->number (car arguments)))
(define lang-dir (cadr arguments))
(define object-root (format "build/bench/o~a" level))

(define (ensure-directory d)
  (unless (or (string=? d "") (file-directory? d))
    (ensure-directory (path-parent d))
    (mkdir d)))

(ensure-directory (string-append object-root "/src"))
(ensure-directory (string-append object-root "/lang"))
(optimize-level level)
(library-directories
  (list (cons "src" (string-append object-root "/src"))
        (cons (string-append lang-dir "/src") (string-append object-root "/lang"))))
(compile-imported-libraries #t)
(compile-file-message #f)

(import (at-exp reader) (lang reader))

(define megabyte 1000000)

(define (repeat-to-size s)
  (call-with-string-output-port
    (lambda (port)
      (do ([size 0 (+ size (string-length s))]) ((>= size megabyte))
        (put-string port s)))))

(define plain
  (repeat-to-size
    "Text without a form in it, in lines about as long as prose has, with (some) punctuation.\n"))

(define tagged
  (repeat-to-size
    "A @b{bold} word, @link[\"page.html\" 'class \"x\"]{a @em{nested} link} and @|name|.\n  @item{@(+ 1 2) more@;{a comment}}\n"))

(define code
  (repeat-to-size
    "(define (f name) (g name @b{bold @em[1]{nested}} '(1 2 \"three\")))\n"))

(define at (make-at-syntax #\@ values default-assemble))
(define at-readtable (at-syntax-readtable at default-readtable))
(define sfd (make-source-file-descriptor "text" (open-bytevector-input-port (bytevector))))

(define (read-inside sfd)
  (lambda (text) (at-read-inside at (open-input-string text) sfd)))

(define (read-code readtable)
  (lambda (text)
    (read-all (make-annotating-reader (open-input-string text) sfd readtable (read-mode chez)))))

(define (milliseconds thunk)
  (let ([start (current-time 'time-monotonic)])
    (thunk)
    (let ([time (time-difference (current-time 'time-monotonic) start)])
      (+ (* 1e3 (time-second time)) (/ (time-nanosecond time) 1e6)))))

(define (allocated) (+ (bytes-allocated) (bytes-deallocated)))

(define (measure name kind read text)
  (let ([runs (make-vector 15)])
    (do ([i 0 (fx+ i 1)]) ((fx= i 3)) (read text))
    (collect (collect-maximum-generation))
    (let ([before (allocated)])
      (do ([i 0 (fx+ i 1)]) ((fx= i 15))
        (vector-set! runs i (milliseconds (lambda () (read text)))))
      (write
        (list name kind (vector-ref (vector-sort < runs) 7) (/ (- (allocated) before) 15e6)))
      (newline))))

(measure "plain text" "datums" (read-inside #f) plain)
(measure "plain text" "annotations" (read-inside sfd) plain)
(measure "heavily tagged text" "datums" (read-inside #f) tagged)
(measure "heavily tagged text" "annotations" (read-inside sfd) tagged)
(measure "code with forms" "annotations" (read-code at-readtable) code)
(measure "code with forms, @ as Chez reads it" "annotations"
  (read-code
    (readtable-extend-datum-start default-readtable #\@
      (lambda (r c start) (reader-annotate r '@ start))))
  code)
