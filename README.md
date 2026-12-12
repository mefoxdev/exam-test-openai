# Telegram-бот SVG → PNG на Common Lisp

Бот принимает SVG до 5 МБ, сохраняет размеры и прозрачность при конвертации и отправляет результат как файл `result.png`. Для рендеринга используется `rsvg-convert`, для получения сообщений — long polling.

## Запуск на Debian или Ubuntu

1. Создайте бота командой `/newbot` в [@BotFather](https://t.me/BotFather) и скопируйте токен.
2. Установите зависимости.

   ```bash
   sudo apt install sbcl cl-yason curl librsvg2-bin coreutils util-linux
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

Если при запуске ASDF сообщает `Component :YASON not found`, установите `cl-yason` командой из шага 2. Пакет `sbcl` сам по себе не устанавливает эту библиотеку.

[Telegram Bot API](https://core.telegram.org/bots/api) · [Руководство rsvg-convert](https://manpages.debian.org/trixie/librsvg2-bin/rsvg-convert.1.en.html)
