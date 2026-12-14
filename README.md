# Telegram-бот SVG → PNG на Common Lisp

Бот принимает SVG до 5 МБ, сохраняет размеры и прозрачность при конвертации и отправляет результат как файл `result.png`. Для рендеринга используется `rsvg-convert`, для получения сообщений — long polling.

## Запуск на Debian или Ubuntu

1. Создайте бота командой `/newbot` в [@BotFather](https://t.me/BotFather) и скопируйте токен.
2. Установите зависимости.

   ```bash
   sudo apt install sbcl cl-yason cl-alexandria cl-trivial-gray-streams curl librsvg2-bin coreutils util-linux
   ```

3. Из папки с проектом запустите команду ниже. Вставьте токен, когда появится приглашение.

   ```bash
   bash -c '
     read -rs -p "Токен Telegram: " token || exit 1
     printf "\n"
     exec ./run.sh -t "$token"
   '
   ```

4. Откройте чат с ботом и отправьте `.svg` как файл. Чтобы остановить бота, нажмите Ctrl+C в терминале.

SVG со ссылками на отдельные файлы лучше заранее сохранить со встроенными ресурсами.

Если ASDF сообщает `Component :ALEXANDRIA not found` или `Component :TRIVIAL-GRAY-STREAMS not found`, установите `cl-alexandria` и `cl-trivial-gray-streams` командой из шага 2. Пакет `cl-yason` в Ubuntu 24.04 не подтягивает эти библиотеки автоматически.

[Telegram Bot API](https://core.telegram.org/bots/api) · [Руководство rsvg-convert](https://manpages.debian.org/trixie/librsvg2-bin/rsvg-convert.1.en.html)

## Лицензия

[BSD 3-Clause](LICENSE).
