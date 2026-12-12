;;;; Telegram-бот SVG → PNG. Запуск: sbcl --script bot.lisp

(require :asdf)
(handler-case
    (asdf:load-system :yason)
  (asdf:missing-component (condition)
    (format *error-output*
            "Не удалось загрузить Yason (~A).~%На Debian или Ubuntu установите библиотеки Common Lisp:~%  sudo apt install cl-yason cl-alexandria cl-trivial-gray-streams~%"
            condition)
    (uiop:quit 1)))

(in-package :cl-user)

(defvar *bot-token*)
(defparameter *telegram-url* "https://api.telegram.org")
(defconstant +max-svg-bytes+ 5242880)

(defun json-field (object key)
  (when (hash-table-p object)
    (gethash key object)))

(defun curl-request (url &rest arguments)
  ;; Передаём URL через stdin, чтобы токен не попал в список аргументов процесса.
  (when (find-if (lambda (character)
                  (or (find character '(#\" #\\))
                      (< (char-code character) 32)))
                url)
    (error "Недопустимый URL."))
  (uiop:run-program
   (append '("curl" "--disable" "--silent" "--globoff"
             "--connect-timeout" "10" "--max-time" "45" "--config" "-")
           arguments)
   :input (make-string-input-stream (format nil "url = \"~A\"~%" url))
   :output :string :error-output nil :external-format :utf-8))

(defun telegram (method &rest arguments)
  (let* ((url (format nil "~A/bot~A/~A" *telegram-url* *bot-token* method))
         (response (yason:parse (apply #'curl-request url arguments))))
    (unless (eq t (json-field response "ok"))
      (error "Telegram ~A, код ~A." method (json-field response "error_code")))
    (json-field response "result")))

(defun send-message (chat-id message)
  (telegram "sendMessage"
            "--data-urlencode" (format nil "chat_id=~D" chat-id)
            "--data-urlencode" (concatenate 'string "text=" message)))

(defun download-svg (file-id destination)
  (let* ((file (telegram "getFile" "--data-urlencode"
                         (concatenate 'string "file_id=" file-id)))
         (remote-path (json-field file "file_path")))
    (unless (and (stringp remote-path) (plusp (length remote-path)))
      (error "Telegram не вернул путь к файлу."))
    (curl-request (format nil "~A/file/bot~A/~A" *telegram-url* *bot-token* remote-path)
                  "--fail" "--max-filesize" (write-to-string +max-svg-bytes+)
                  "--output" (namestring destination))))

(defun render-png (svg png)
  ;; stdin позволяет передать SVG без базового URL для внешних ссылок.
  (uiop:run-program
   (list "timeout" "--kill-after=2s" "15s"
         "prlimit" "--as=536870912" "--fsize=41943040" "--"
         "rsvg-convert" "--format=png" "--output" (namestring png))
   :input svg :output nil :error-output nil))

(defun convert-document (chat-id file-id)
  (let* ((directory (uiop:ensure-directory-pathname
                     (uiop:run-program '("mktemp" "-d" "/tmp/svg-bot.XXXXXXXX")
                                       :output '(:string :stripped t))))
         (svg (merge-pathnames "input.svg" directory))
         (png (merge-pathnames "result.png" directory)))
    (unwind-protect
         (progn
           (download-svg file-id svg)
           (render-png svg png)
           (telegram "sendDocument"
                     "--form-string" (format nil "chat_id=~D" chat-id)
                     "--form" (format nil "document=@~A;type=image/png"
                                      (namestring png))))
      (uiop:delete-directory-tree directory :validate t :if-does-not-exist :ignore))))

(defun svg-document-p (document)
  (let ((name (json-field document "file_name")))
    (or (equal (json-field document "mime_type") "image/svg+xml")
        (and (stringp name) (>= (length name) 4)
             (string-equal name ".svg" :start1 (- (length name) 4))))))

(defun handle-update (update)
  (let* ((message (json-field update "message"))
         (chat-id (json-field (json-field message "chat") "id"))
         (document (json-field message "document"))
         (size (json-field document "file_size")))
    (when chat-id
      (cond
        ((not (svg-document-p document))
         (send-message chat-id "Пришлите SVG как файл, и я верну PNG."))
        ((and (integerp size) (> size +max-svg-bytes+))
         (send-message chat-id "Пришлите SVG размером до 5 МБ."))
        (t
         (handler-case
             (convert-document chat-id (json-field document "file_id"))
           (error (condition)
             (format *error-output* "~A~%" condition)
             (send-message chat-id "Не удалось получить PNG. Проверьте SVG и попробуйте ещё раз."))))))))

(defun main ()
  (let ((*bot-token* (uiop:getenv "BOT_TOKEN"))
        (offset 0))
    (unless (and *bot-token* (plusp (length *bot-token*)))
      (error "Задайте BOT_TOKEN перед запуском."))
    (let ((bot (telegram "getMe")))
      (format t "Бот @~A запущен.~%" (json-field bot "username")))
    (loop
      (handler-case
          (dolist (update (telegram "getUpdates"
                                    "--data" "timeout=30"
                                    "--data" (format nil "offset=~D" offset)
                                    "--data-urlencode" "allowed_updates=[\"message\"]"))
            (setf offset (1+ (json-field update "update_id")))
            (handler-case (handle-update update)
              (error (condition)
                (format *error-output* "Ошибка обработки сообщения. ~A~%" condition))))
        (error (condition)
          (format *error-output* "Ошибка опроса Telegram. ~A~%" condition)
          (sleep 3))))))

(main)
