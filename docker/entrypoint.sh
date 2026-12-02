#!/bin/sh
# Этот скрипт запускается при старте контейнера на Render
set -e

# Render передаёт свой порт в переменной PORT (обычно 10000)
if [ -n "$PORT" ]; then
    sed -i "s/Listen 80/Listen ${PORT}/" /etc/apache2/ports.conf
    sed -i "s/:80>/:${PORT}>/" /etc/apache2/sites-available/000-default.conf
fi

# Адрес сайта (Render сам знает внешний URL)
if [ -z "$APP_URL" ] && [ -n "$RENDER_EXTERNAL_URL" ]; then
    export APP_URL="$RENDER_EXTERNAL_URL"
fi

# Правильный ключ приложения (Laravel требует base64-ключ 32 байта)
if [ -z "$APP_KEY" ]; then
    [ -f .env ] || cp .env.example .env
    php artisan key:generate --force
    export APP_KEY=$(grep '^APP_KEY=' .env | cut -d '=' -f 2-)
fi

# Права на запись для Apache
chown -R www-data:www-data storage bootstrap/cache || true

# Чистим старый кеш конфигурации
php artisan config:clear || true

# Создаём таблицы и админа (admin / admin123) — при повторном запуске ничего не ломается
php artisan migrate --force --seed || echo "!!! Миграции не выполнились — проверь переменные DB_* на Render"

apache2-foreground
