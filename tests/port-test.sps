#!chezscheme
(import (chezscheme) (test) (at-exp reader) (lang reader) (reading))

(define path "build/port-test.txt")

(define texts
  '("ééé @b{one\n         two}"
    "\n  é @b{é one\n           two}"
    "世界世界世界世界 @b{世\n                  界}"
    "é世é世é世é世é世é世é @b{one\n    two\n  three}"
    "a line that is longer than the window\n@b{é\n        two}"
    "é\r\n@b{é\r\n    two}"
    "é @f|<<{é|<<@g{é}|<<{é}>>|\n é}>>|é"))

(define (write-file text codec)
  (call-with-port (open-file-output-port path (file-options no-fail) (buffer-mode block)
                    (make-transcoder codec (eol-style none)))
    (lambda (port) (put-string port text))))

(define (check-same text codec mode)
  (define (open)
    (open-file-input-port path (file-options) (buffer-mode block)
      (make-transcoder codec (eol-style none) mode)))
  (define readtable (at-syntax-readtable at default-readtable))
  (write-file text codec)
  (check-equal? (read-inside text)
    (call-with-port (open) (lambda (port) (at-read-inside at port #f))))
  (check-equal? (read-code text)
    (call-with-port (open)
      (lambda (port) (read-all (make-reader port readtable (read-mode chez)))))))

(define-syntax test-codec
  (syntax-rules ()
    [(_ name codec mode)
     (test name
       (for-each (lambda (text) (test (format "~s" text) (check-same text codec mode))) texts))]))

(test-codec "a UTF-8 file port reads as a string port does" (utf-8-codec) (error-handling-mode replace))
(test-codec "so does one that raises on bad text" (utf-8-codec) (error-handling-mode raise))
(test-codec "and one that ignores bad text" (utf-8-codec) (error-handling-mode ignore))
(test-codec "and a UTF-16 one" (utf-16be-codec) (error-handling-mode raise))
(test-codec "and a UTF-16 one that replaces bad text" (utf-16be-codec) (error-handling-mode replace))

(test "a column is found from any distance into a line of long characters"
  (do ([i 0 (fx+ i 1)]) ((fx= i 40))
    (check-same
      (format "~a @b{one\n~a two}" (make-string i #\🙂) (make-string (fx+ i 6) #\space))
      (utf-8-codec) (error-handling-mode raise))))

(test "a file port reads the same wherever its buffer ends"
  (let ([text (call-with-string-output-port
                (lambda (port)
                  (do ([i 0 (fx+ i 1)]) ((fx= i 3000))
                    (put-string port "@b @|c| é@d{e  \n f}@#t|{g}| @;h\n@#(1)[2] "))))])
    (check-same text (utf-8-codec) (error-handling-mode raise)))
  (for-each
    (lambda (text) (check-same text (utf-8-codec) (error-handling-mode raise)))
    '("@b" "a @b" "@|b|" "a @;" "@#t" "@'b" "a @(b)" "a@\"b\"")))

(test "open-input-file reads as a string port does"
  (let ([text (car texts)])
    (write-file text (utf-8-codec))
    (check-equal? '("ééé " (b "one" "\n" "  " "two"))
      (call-with-input-file path (lambda (port) (at-read-inside at port #f))))))

(test "a file port's ranges count bytes and open-source-port's characters"
  (write-file "héé @b" (utf-8-codec))
  (check-equal? '((0 6 "héé ") (7 8 b))
    (call-with-input-file path (lambda (port) (ranges (at-read-inside at port sfd)))))
  (let-values ([(port sfd) (open-source-port path)])
    (check-equal? '((0 4 "héé ") (5 6 b)) (ranges (at-read-inside at port sfd)))))
