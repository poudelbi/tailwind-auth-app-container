FROM ubuntu:22.04

LABEL maintainer="Laravel Application"

# Prevent interactive prompts during package installation
ENV DEBIAN_FRONTEND=noninteractive

# Install system dependencies
RUN apt-get update && apt-get install -y \
    curl \
    zip \
    unzip \
    git \
    supervisor \
    nginx \
    sudo \
    gnupg \
    lsb-release \
    libicu-dev \
    libzip-dev \
    libonig-dev \
    libxml2-dev \
    libpng-dev \
    libjpeg-dev \
    libfreetype6-dev \
    locales \
    && rm -rf /var/lib/apt/lists/*

# Install PHP 8.2 with required extensions
RUN apt-get update && apt-get install -y \
    php8.2 \
    php8.2-cli \
    php8.2-common \
    php8.2-curl \
    php8.2-mbstring \
    php8.2-xml \
    php8.2-zip \
    php8.2-bcmath \
    php8.2-gd \
    php8.2-pgsql \
    php8.2-sqlite3 \
    php8.2-redis \
    php8.2-dev \
    && rm -rf /var/lib/apt/lists/*

# Configure PHP
RUN echo "upload_max_filesize = 100M" >> /etc/php/8.2/cli/php.ini && \
    echo "post_max_size = 100M" >> /etc/php/8.2/cli/php.ini && \
    echo "memory_limit = 512M" >> /etc/php/8.2/cli/php.ini

RUN echo "upload_max_filesize = 100M" >> /etc/php/8.2/fpm/php.ini && \
    echo "post_max_size = 100M" >> /etc/php/8.2/fpm/php.ini && \
    echo "memory_limit = 512M" >> /etc/php/8.2/fpm/php.ini

# Enable PHP-FPM
RUN sed -i 's/listen = .*/listen = 0.0.0.0:9000/' /etc/php/8.2/fpm/pool.d/www.conf

# Install Composer
RUN curl -sS https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin --filename=composer

# Install Node.js and npm
RUN curl -fsSL https://deb.nodesource.com/setup_18.x | bash - && \
    apt-get install -y nodejs && \
    rm -rf /var/lib/apt/lists/*

# Set working directory
WORKDIR /var/www/html

# Copy application files
COPY . /var/www/html

# Set proper permissions
RUN chown -R www-data:www-data /var/www/html && \
    chmod -R 755 /var/www/html && \
    chmod -R 775 /var/www/html/storage && \
    chmod -R 775 /var/www/html/bootstrap/cache

# Configure sudo for www-data user (needed for application management)
RUN echo "www-data ALL=(ALL) NOPASSWD: ALL" >> /etc/sudoers

# Configure sudo credentials from config
SUDO_USER=${SUDO_USERNAME:-www-data}
SUDO_PASS=${SUDO_PASSWORD:-$$N3xtmors3}
echo "${SUDO_USER}:${SUDO_PASS}" | chpasswd

# Create supervisord configuration
RUN mkdir -p /var/log/supervisor
RUN echo -e "[supervisord]\n\
nodaemon=true\n\
logfile=/var/log/supervisor/supervisord.log\n\
logfile_maxbytes=10MB\n\
logfile_backups=10\n\
loglevel=info\n\
pidfile=/var/run/supervisord.pid\n\
childlogdir=/var/log/supervisor\n\
\n\
[program:php-fpm]\n\
command=/usr/sbin/php-fpm8.2 -F\n\
priority=1\n\
autostart=true\n\
autorestart=true\n\
stdout_logfile=/var/log/supervisor/php-fpm.log\n\
stderr_logfile=/var/log/supervisor/php-fpm_error.log" > /etc/supervisor/conf.d/supervisord.conf

# Expose port
EXPOSE 9000

CMD ["/usr/bin/supervisord", "-c", "/etc/supervisor/conf.d/supervisord.conf"]