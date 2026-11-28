#!/bin/bash

# Nimbus Control Panel - Installer Script
# One-command installation for Ubuntu/Debian servers
# Usage:   curl -sSL https://raw.githubusercontent.com/sudhirrajai/Nimbus/main/install.sh | sudo bash
# Smart:   curl -sSL https://raw.githubusercontent.com/sudhirrajai/Nimbus/main/install.sh | sudo bash -s -- --skip-existing
# Uninstall: curl -sSL https://raw.githubusercontent.com/sudhirrajai/Nimbus/main/uninstall.sh | sudo bash

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

INSTALLER_VERSION="1.2.5"

# Configuration
NIMBUS_DIR="/usr/local/nimbus"
NIMBUS_USER="www-data"
NIMBUS_PORT="2095"
PHP_VERSION="8.3"
NODE_VERSION="22"
GITHUB_REPO="https://github.com/sudhirrajai/Nimbus.git"
INSTALL_MODE="git"
ROOOK_URL=""
VMCORE_URL=""
SKIP_EXISTING=false
LICENSE_KEY=""
PANEL_SYSTEM_USER=""
DB_ENGINE="mariadb"
DB_ROOT_USER="root"
DB_ROOT_PASS=""
DB_AUTH_MODE="socket"
IS_UNINSTALL=false

while [ $# -gt 0 ]; do
    case "$1" in
        --skip-existing)
            SKIP_EXISTING=true
            shift
            ;;
        --license=*)
            LICENSE_KEY="${1#*=}"
            shift
            ;;
        --license|-l)
            LICENSE_KEY="$2"
            shift 2
            ;;
        --port=*)
            NIMBUS_PORT="${1#*=}"
            shift
            ;;
        --port|-p)
            NIMBUS_PORT="$2"
            shift 2
            ;;
        --php=*)
            PHP_VERSION="${1#*=}"
            shift
            ;;
        --php|--php-version)
            PHP_VERSION="$2"
            shift 2
            ;;
        --php-version=*)
            PHP_VERSION="${1#*=}"
            shift
            ;;
        --uninstall|uninstall)
            IS_UNINSTALL=true
            shift
            ;;
        *)
            shift
            ;;
    esac
done

detect_panel_system_user() {
    if [ -n "${SUDO_USER:-}" ] && id -u "${SUDO_USER}" >/dev/null 2>&1; then
        PANEL_SYSTEM_USER="${SUDO_USER}"
        return
    fi

    PANEL_SYSTEM_USER=$(awk -F: '$3 >= 1000 && $1 != "nobody" && $7 !~ /(nologin|false)/ { print $1; exit }' /etc/passwd)

    if [ -z "$PANEL_SYSTEM_USER" ]; then
        PANEL_SYSTEM_USER="$NIMBUS_USER"
    fi
}

package_installed() {
    dpkg -s "$1" >/dev/null 2>&1
}

all_packages_installed() {
    for package in "$@"; do
        if ! package_installed "$package"; then
            return 1
        fi
    done

    return 0
}

node_version_ok() {
    command -v node >/dev/null 2>&1 || return 1
    command -v npm >/dev/null 2>&1 || return 1
    local installed_major
    installed_major=$(node -e "process.stdout.write(String(process.version.match(/^v(\d+)/)[1]))" 2>/dev/null)
    [ "${installed_major}" -ge "${NODE_VERSION}" ] 2>/dev/null
}

detect_database_engine() {
    if package_installed mariadb-server || command -v mariadb >/dev/null 2>&1; then
        DB_ENGINE="mariadb"
        return
    fi

    if package_installed mysql-server || command -v mysql >/dev/null 2>&1; then
        DB_ENGINE="mysql"
        return
    fi

    DB_ENGINE="mariadb"
}

prompt_database_credentials() {
    echo ""
    echo -e "${BLUE}Database access for Nimbus${NC}"
    echo -e "Detected database engine: ${GREEN}${DB_ENGINE}${NC}"
    read -r -p "Database root/admin username [root]: " INPUT_DB_ROOT_USER < /dev/tty
    DB_ROOT_USER="${INPUT_DB_ROOT_USER:-root}"
    read -r -s -p "Database password for ${DB_ROOT_USER} (leave blank for socket auth): " INPUT_DB_ROOT_PASS < /dev/tty
    echo ""

    if [ -n "$INPUT_DB_ROOT_PASS" ]; then
        DB_ROOT_PASS="$INPUT_DB_ROOT_PASS"
        DB_AUTH_MODE="password"
    else
        DB_ROOT_PASS=""
        DB_AUTH_MODE="socket"
    fi
}

run_db_command() {
    local sql="$1"

    if [ "$DB_AUTH_MODE" = "password" ]; then
        mysql -u"${DB_ROOT_USER}" -p"${DB_ROOT_PASS}" -e "$sql"
    else
        if [ "$DB_ROOT_USER" = "root" ]; then
            mysql -e "$sql"
        else
            mysql -u"${DB_ROOT_USER}" -e "$sql"
        fi
    fi
}

verify_database_credentials() {
    if run_db_command "SELECT 1;" >/dev/null 2>&1; then
        return 0
    fi

    return 1
}

upsert_env() {
    local key="$1"
    local value="$2"
    local env_file="$3"

    if grep -q "^${key}=" "$env_file"; then
        sed -i "s|^${key}=.*|${key}=${value}|" "$env_file"
    else
        echo "${key}=${value}" >> "$env_file"
    fi
}

echo -e "${BLUE}"
echo "╔══════════════════════════════════════════════════════════════╗"
echo "║                                                              ║"
echo "║     ███╗   ██╗██╗███╗   ███╗██████╗ ██╗   ██╗███████╗        ║"
echo "║     ████╗  ██║██║████╗ ████║██╔══██╗██║   ██║██╔════╝        ║"
echo "║     ██╔██╗ ██║██║██╔████╔██║██████╔╝██║   ██║███████╗        ║"
echo "║     ██║╚██╗██║██║██║╚██╔╝██║██╔══██╗██║   ██║╚════██║        ║"
echo "║     ██║ ╚████║██║██║ ╚═╝ ██║██████╔╝╚██████╔╝███████║        ║"
echo "║     ╚═╝  ╚═══╝╚═╝╚═╝     ╚═╝╚═════╝  ╚═════╝ ╚══════╝        ║"
echo "║                                                              ║"
echo "║              Control Panel Installer v1.2.5                  ║"
echo "║                                                              ║"
echo "╚══════════════════════════════════════════════════════════════╝"
echo -e "${NC}"

# Check if running as root
if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}Error: Please run as root (sudo)${NC}"
    exit 1
fi

# ─────────────────────────────────────────────────────────────────
# UNINSTALL mode — redirect to dedicated uninstall.sh
# ─────────────────────────────────────────────────────────────────
if [ "$IS_UNINSTALL" = true ]; then
    echo -e "${YELLOW}Redirecting to the dedicated Nimbus uninstaller...${NC}"

    # If uninstall.sh exists locally (e.g. cloned repo), use it directly
    if [ -f "${NIMBUS_DIR}/uninstall.sh" ]; then
        bash "${NIMBUS_DIR}/uninstall.sh"
    else
        REINSTALL_UNINSTALL="https://raw.githubusercontent.com/sudhirrajai/Nimbus/main/uninstall.sh"
        if [ -n "$VMCORE_URL" ] && [ "$VMCORE_URL" != "{{VMCORE_URL}}" ]; then
            REINSTALL_UNINSTALL="${VMCORE_URL}/uninstall"
        fi
        curl -sSL "${REINSTALL_UNINSTALL}" | bash
    fi
    exit $?
fi

# Check OS
if [ -f /etc/os-release ]; then
    . /etc/os-release
    OS_ID="${ID:-}"
    OS_CODENAME="${VERSION_CODENAME:-}"
else
    OS_ID=""
    OS_CODENAME=""
fi

if [ -z "$OS_ID" ] && [ -f /etc/debian_version ]; then
    OS_ID="debian"
fi

if [[ "$OS_ID" != "ubuntu" && "$OS_ID" != "debian" ]]; then
    echo -e "${RED}Error: This script only supports Ubuntu and Debian (detected: ${OS_ID:-unknown})${NC}"
    exit 1
fi

detect_panel_system_user
detect_database_engine

echo -e "${GREEN}[1/12]${NC} Updating system packages..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
if [ "$SKIP_EXISTING" = false ]; then
    apt-get upgrade -y
else
    echo -e "${YELLOW}Skipping full system upgrade (--skip-existing enabled).${NC}"
fi

echo -e "${GREEN}[2/12]${NC} Installing essential packages..."
ESSENTIAL_PACKAGES=(
    curl wget git unzip zip
    apt-transport-https
    ca-certificates
    gnupg lsb-release
    acl sudo fail2ban sqlite3
    ufw cron
    redis-server
    certbot python3-certbot-nginx
)
if [ "$OS_ID" = "ubuntu" ] || apt-cache show software-properties-common >/dev/null 2>&1; then
    ESSENTIAL_PACKAGES+=(software-properties-common)
fi
if [ "$SKIP_EXISTING" = true ] && all_packages_installed "${ESSENTIAL_PACKAGES[@]}"; then
    echo -e "${YELLOW}Essential packages already installed. Skipping.${NC}"
else
    apt-get install -y "${ESSENTIAL_PACKAGES[@]}"
fi

# Enable and start Redis server
if command -v redis-server >/dev/null 2>&1; then
    systemctl enable redis-server 2>/dev/null || true
    systemctl start redis-server 2>/dev/null || true
fi

echo -e "${GREEN}[3/12]${NC} Installing Nginx..."
if [ "$SKIP_EXISTING" = true ] && package_installed nginx; then
    echo -e "${YELLOW}Nginx already installed. Skipping package install.${NC}"
else
    apt-get install -y nginx
fi
systemctl enable nginx
systemctl start nginx

# Security: Enforce TLS 1.2/1.3 minimums and hide Nginx version tokens
sed -i 's/ssl_protocols TLSv1 TLSv1.1 TLSv1.2 TLSv1.3;/ssl_protocols TLSv1.2 TLSv1.3;/' /etc/nginx/nginx.conf 2>/dev/null || true
sed -i 's/# server_tokens off;/server_tokens off;/' /etc/nginx/nginx.conf 2>/dev/null || true
systemctl reload nginx 2>/dev/null || true

# Clean up any stale or broken systemd overrides from previous runs to prevent apt-get install from crashing
rm -f /etc/systemd/system/php*-fpm.service.d/nimbus.conf
systemctl daemon-reload

echo -e "${GREEN}[4/12]${NC} Installing PHP ${PHP_VERSION}..."
PHP_CORE_PACKAGES=(
    php${PHP_VERSION}
    php${PHP_VERSION}-fpm
    php${PHP_VERSION}-cli
    php${PHP_VERSION}-mysql
    php${PHP_VERSION}-pgsql
    php${PHP_VERSION}-sqlite3
    php${PHP_VERSION}-gd
    php${PHP_VERSION}-curl
    php${PHP_VERSION}-zip
    php${PHP_VERSION}-mbstring
    php${PHP_VERSION}-xml
    php${PHP_VERSION}-bcmath
    php${PHP_VERSION}-intl
)
if [ "$SKIP_EXISTING" = true ] && all_packages_installed "${PHP_CORE_PACKAGES[@]}"; then
    echo -e "${YELLOW}PHP ${PHP_VERSION} stack already installed. Skipping package install.${NC}"
else
    if [ "$OS_ID" = "debian" ]; then
        DEBIAN_DIST="${OS_CODENAME}"
        if [ -z "$DEBIAN_DIST" ] || ! curl -fsIL "https://packages.sury.org/php/dists/${DEBIAN_DIST}/Release" >/dev/null 2>&1; then
            echo -e "${YELLOW}Notice: Sury PHP repo does not have dist '${DEBIAN_DIST}'. Falling back to 'bookworm'...${NC}"
            DEBIAN_DIST="bookworm"
        fi
        echo -e "${YELLOW}Configuring Ondřej Surý PHP repository for Debian (${DEBIAN_DIST})...${NC}"
        mkdir -p /etc/apt/keyrings
        curl -fsSL https://packages.sury.org/php/apt.gpg | gpg --dearmor --yes -o /etc/apt/keyrings/sury-php.gpg
        echo "deb [signed-by=/etc/apt/keyrings/sury-php.gpg] https://packages.sury.org/php/ ${DEBIAN_DIST} main" > /etc/apt/sources.list.d/sury-php.list
    else
        add-apt-repository ppa:ondrej/php -y
        # Fallback to previous LTS (noble) if the current Ubuntu codename is not supported by the PPA yet
        CODENAME=$(lsb_release -sc)
        if [ "$CODENAME" = "resolute" ] || ! curl -fsIL "https://ppa.launchpadcontent.net/ondrej/php/ubuntu/dists/${CODENAME}/Release" >/dev/null 2>&1; then
            echo -e "${YELLOW}Warning: PPA ppa:ondrej/php may not support '${CODENAME}'. Falling back to 'noble'...${NC}"
            for f in /etc/apt/sources.list.d/*ondrej*php*.sources; do
                [ -f "$f" ] && sed -i "s/Suites: ${CODENAME}/Suites: noble/g" "$f"
            done
            for f in /etc/apt/sources.list.d/*ondrej*php*.list; do
                [ -f "$f" ] && sed -i "s/${CODENAME}/noble/g" "$f"
            done
        fi
    fi
    apt-get update -y
    apt-get install -y "${PHP_CORE_PACKAGES[@]}"
    apt-get install -y php${PHP_VERSION}-opcache php${PHP_VERSION}-redis php${PHP_VERSION}-imagick php${PHP_VERSION}-dom 2>/dev/null || true
fi


systemctl enable php${PHP_VERSION}-fpm
systemctl start php${PHP_VERSION}-fpm

# Security: Disable PHP version fingerprinting (expose_php = Off)
sed -i 's/^expose_php = On/expose_php = Off/' /etc/php/*/fpm/php.ini /etc/php/*/cli/php.ini 2>/dev/null || true
systemctl reload php${PHP_VERSION}-fpm 2>/dev/null || true

echo -e "${GREEN}[5/12]${NC} Installing MariaDB..."
if [ "$SKIP_EXISTING" = true ] && { all_packages_installed mariadb-server mariadb-client || all_packages_installed mysql-server mysql-client; }; then
    echo -e "${YELLOW}${DB_ENGINE^} already installed. Skipping database package install.${NC}"
else
    apt-get install -y mariadb-server mariadb-client
    DB_ENGINE="mariadb"
fi
DB_SERVICE_NAME="mariadb"
if systemctl list-unit-files | grep -q '^mysql\.service'; then
    DB_SERVICE_NAME="mysql"
fi
if [ "$DB_ENGINE" = "mariadb" ] && systemctl list-unit-files | grep -q '^mariadb\.service'; then
    DB_SERVICE_NAME="mariadb"
fi
systemctl enable "${DB_SERVICE_NAME}" || true
systemctl start "${DB_SERVICE_NAME}" || true

# Wait for database service to be ready
echo -e "${YELLOW}Waiting for ${DB_ENGINE^} to be ready...${NC}"
for i in $(seq 1 30); do
    if mysqladmin ping --silent 2>/dev/null; then
        echo -e "${GREEN}${DB_ENGINE^} is ready${NC}"
        break
    fi
    sleep 1
done

# Database root/admin access
MYSQL_ROOT_PASS=$(openssl rand -base64 24)

# First, try socket auth (works on fresh installs where root uses unix_socket).
# If that fails, prompt the user for credentials.
if [ "$SKIP_EXISTING" = true ]; then
    prompt_database_credentials
    if ! verify_database_credentials; then
        echo -e "${RED}Unable to authenticate to ${DB_ENGINE} with the provided credentials.${NC}"
        exit 1
    fi
else
    # Fresh install: verify socket auth works; if not, ask for credentials
    if ! verify_database_credentials; then
        echo -e "${YELLOW}Socket authentication failed. Prompting for database credentials...${NC}"
        prompt_database_credentials
        if ! verify_database_credentials; then
            echo -e "${RED}Unable to authenticate to ${DB_ENGINE}. Cannot continue.${NC}"
            exit 1
        fi
    fi
fi

# Secure fresh MariaDB installs
# On fresh installs, root uses unix_socket auth (no password needed via sudo).
# We try the MariaDB-specific combined syntax first, fall back to plain password if needed.

if [ "$SKIP_EXISTING" = true ]; then
    echo -e "${YELLOW}Skipping ${DB_ENGINE^} root-auth changes (--skip-existing enabled).${NC}"
else
    # Try combined unix_socket OR native_password auth (MariaDB 10.4+)
    run_db_command "ALTER USER 'root'@'localhost' IDENTIFIED VIA unix_socket OR mysql_native_password USING PASSWORD('${MYSQL_ROOT_PASS}');" 2>/dev/null || \
        run_db_command "ALTER USER 'root'@'localhost' IDENTIFIED BY '${MYSQL_ROOT_PASS}';" 2>/dev/null || \
        echo -e "${YELLOW}Note: root auth method unchanged (unix_socket will be used)${NC}"

    run_db_command "DELETE FROM mysql.user WHERE User='';" 2>/dev/null || true
    run_db_command "DELETE FROM mysql.user WHERE User='root' AND Host NOT IN ('localhost', '127.0.0.1', '::1');" 2>/dev/null || true
    run_db_command "DROP DATABASE IF EXISTS test;" 2>/dev/null || true
    run_db_command "DELETE FROM mysql.db WHERE Db='test' OR Db='test\\_%';" 2>/dev/null || true
    run_db_command "FLUSH PRIVILEGES;" 2>/dev/null || true
fi

echo -e "${GREEN}[6/12]${NC} Installing Composer & WP-CLI..."
if [ "$SKIP_EXISTING" = true ] && command -v composer >/dev/null 2>&1; then
    echo -e "${YELLOW}Composer already installed. Skipping.${NC}"
else
    curl -sS https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin --filename=composer
fi

# Install WP-CLI globally for WordPress management
if [ "$SKIP_EXISTING" = true ] && command -v wp >/dev/null 2>&1; then
    echo -e "${YELLOW}WP-CLI already installed. Skipping.${NC}"
else
    echo -e "${YELLOW}Installing WP-CLI...${NC}"
    curl -sS https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar -o /usr/local/bin/wp
    chmod +x /usr/local/bin/wp
fi

echo -e "${GREEN}[7/12]${NC} Installing Node.js ${NODE_VERSION}..."
# Clear stale apt cache before touching nodesource repo
apt-get clean
rm -rf /var/lib/apt/lists/*

NODE_INSTALLED=false

if [ "$SKIP_EXISTING" = true ] && node_version_ok; then
    NODE_INSTALLED=true
    echo -e "${YELLOW}Compatible Node.js $(node -v) and npm $(npm -v) already installed. Skipping.${NC}"
fi

# --- Attempt 1-3: nodesource repo ---
for ATTEMPT in 1 2 3; do
    if [ "$NODE_INSTALLED" = true ]; then
        break
    fi
    echo -e "  Attempt ${ATTEMPT}/3 via nodesource..."
    if curl -fsSL "https://deb.nodesource.com/setup_${NODE_VERSION}.x" -o /tmp/nodesource_setup.sh; then
        bash /tmp/nodesource_setup.sh && apt-get install -y nodejs && true
        # Only accept if we got the right major version
        if node_version_ok; then
            NODE_INSTALLED=true
            break
        else
            echo -e "  ${YELLOW}nodesource installed wrong Node version ($(node -v 2>/dev/null || echo 'none')), trying again...${NC}"
            apt-get purge -y nodejs libnode* 2>/dev/null || true
            apt-get clean && rm -rf /var/lib/apt/lists/*
        fi
    fi
    if [ $ATTEMPT -lt 3 ]; then
        echo -e "  ${YELLOW}Attempt ${ATTEMPT} failed, retrying in 15s...${NC}"
        sleep 15
    fi
done

# --- Fallback: nvm (works on any distro, no CDN dependency) ---
if [ "$NODE_INSTALLED" = false ]; then
    echo -e "${YELLOW}nodesource unavailable, installing Node.js ${NODE_VERSION} via nvm...${NC}"
    # Remove any wrong-version node first
    apt-get purge -y nodejs libnode* 2>/dev/null || true

    export NVM_DIR="/root/.nvm"
    curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.7/install.sh | bash
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
    nvm install "${NODE_VERSION}"
    nvm use "${NODE_VERSION}"
    nvm alias default "${NODE_VERSION}"

    # Symlink into /usr/local/bin so node/npm/npx are on PATH for all scripts
    NODE_BIN_DIR="$(dirname "$(nvm which ${NODE_VERSION})")"
    ln -sf "${NODE_BIN_DIR}/node" /usr/local/bin/node
    ln -sf "${NODE_BIN_DIR}/npm"  /usr/local/bin/npm
    ln -sf "${NODE_BIN_DIR}/npx"  /usr/local/bin/npx
    NODE_INSTALLED=true
fi

# Ensure 'n' Node version manager is available globally
if [ -f "${NIMBUS_DIR}/scripts/n" ]; then
    cp "${NIMBUS_DIR}/scripts/n" /usr/local/bin/n
    chmod 755 /usr/local/bin/n
    ln -sf /usr/local/bin/n /usr/bin/n
fi

# --- Final verification ---
if ! command -v npm &>/dev/null || ! node_version_ok; then
    echo -e "${RED}ERROR: Node.js ${NODE_VERSION}+ / npm not available after installation!${NC}"
    echo -e "${RED}  node: $(node -v 2>/dev/null || echo 'not found')${NC}"
    echo -e "${RED}  npm:  $(npm  -v 2>/dev/null || echo 'not found')${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Node.js $(node -v) and npm $(npm -v) ready.${NC}"

echo -e "${GREEN}[8/12]${NC} Installing Supervisor..."
apt-get update -y
if [ "$SKIP_EXISTING" = true ] && package_installed supervisor; then
    echo -e "${YELLOW}Supervisor already installed. Skipping package install.${NC}"
else
    apt-get install -y supervisor
fi
systemctl enable supervisor
systemctl start supervisor

echo -e "${GREEN}[9/12]${NC} Installing Nimbus Panel..."
if [ -d "$NIMBUS_DIR" ]; then
    echo -e "${YELLOW}Nimbus directory exists, backing up...${NC}"
    mv $NIMBUS_DIR ${NIMBUS_DIR}_backup_$(date +%Y%m%d_%H%M%S)
fi

if [ "$INSTALL_MODE" = "zip" ] && [ -n "$VMCORE_URL" ]; then
    echo -e "Downloading zip package from ${VMCORE_URL}..."
    mkdir -p "$NIMBUS_DIR"
    wget -O /tmp/nimbus.zip "${VMCORE_URL}/nimbus.zip"
    echo -e "Extracting zip package..."
    unzip -q -o /tmp/nimbus.zip -d "$NIMBUS_DIR"
    rm -f /tmp/nimbus.zip
else
    git clone $GITHUB_REPO $NIMBUS_DIR
fi
cd $NIMBUS_DIR

# Create SQLite database for Nimbus
echo -e "${YELLOW}Creating SQLite database for Nimbus...${NC}"
mkdir -p /usr/local/nimbus/database
touch /usr/local/nimbus/database/database.sqlite
chown -R www-data:www-data /usr/local/nimbus/database
chmod 775 /usr/local/nimbus/database
chmod 664 /usr/local/nimbus/database/database.sqlite

echo -e "${GREEN}[10/12]${NC} Setting up Nimbus..."
cd $NIMBUS_DIR

# Install PHP dependencies
COMPOSER_ALLOW_SUPERUSER=1 composer install --no-dev --optimize-autoloader --no-interaction

# Install Node dependencies and build
npm ci --unsafe-perm
# Use direct path to vite to avoid PATH issues
./node_modules/.bin/vite build

# Setup environment
cp .env.example .env
sed -i "s|APP_URL=.*|APP_URL=http://localhost:${NIMBUS_PORT}|" .env
sed -i "s|^DB_CONNECTION=.*|DB_CONNECTION=sqlite|" .env
sed -i "s|^DB_DATABASE=.*|DB_DATABASE=/usr/local/nimbus/database/database.sqlite|" .env
sed -i "s|^DB_HOST=.*|#DB_HOST=127.0.0.1|" .env
sed -i "s|^DB_PORT=.*|#DB_PORT=3306|" .env
sed -i "s|^DB_USERNAME=.*|#DB_USERNAME=root|" .env
sed -i "s|^DB_PASSWORD=.*|#DB_PASSWORD=|" .env
upsert_env "NIMBUS_GIT_USER" "${PANEL_SYSTEM_USER}" .env
if [ -n "$ROOOK_URL" ]; then
    upsert_env "ROOOK_API_URL" "${ROOOK_URL}" .env
elif [ -n "$VMCORE_URL" ] && [ "$VMCORE_URL" != "{{VMCORE_URL}}" ]; then
    upsert_env "ROOOK_API_URL" "${VMCORE_URL}" .env
fi

# Generate key and run migrations
php artisan key:generate
php artisan migrate --force

# Seed default Asia/Kolkata timezone in panel settings
php artisan tinker --execute="App\Models\Setting::updateOrCreate(['key' => 'timezone'], ['value' => 'Asia/Kolkata']);" >/dev/null 2>&1 || true

# Activate license key if supplied via CLI
if [ -n "$LICENSE_KEY" ]; then
    echo -e "${YELLOW}Activating license key...${NC}"
    php artisan tinker --execute="
        \App\Models\Setting::updateOrCreate(['key' => 'license_key'], ['value' => '${LICENSE_KEY}']);
        try {
            app(\App\Services\LicenseService::class)->verify();
        } catch (\Throwable \$e) {}
    " >/dev/null 2>&1 || true
fi

# Initialize resource history baseline
php artisan nimbus:collect-metrics >/dev/null 2>&1 || true

php artisan config:cache
php artisan route:cache
php artisan view:cache

echo -e "${GREEN}[11/12]${NC} Configuring Isolated Panel Services (Nginx & PHP-FPM)..."
mkdir -p /usr/local/nimbus/nginx
mkdir -p /usr/local/nimbus/php/pool.d

# 1. Write isolated Nginx configuration
tee /usr/local/nimbus/nginx/nimbus-nginx.conf > /dev/null << 'EOF'
user www-data;
worker_processes auto;
pid /run/nimbus-nginx.pid;
include /etc/nginx/modules-enabled/*.conf;

events {
    worker_connections 1024;
}

http {
    include /etc/nginx/mime.types;
    default_type application/octet-stream;
    
    access_log /usr/local/nimbus/storage/logs/nginx_access.log;
    error_log /usr/local/nimbus/storage/logs/nginx_error.log;

    sendfile on;
    keepalive_timeout 65;

    # Security: Hide Nginx server version
    server_tokens off;

    # Rate limiting zone for authentication endpoints (10 requests/minute per IP)
    limit_req_zone $binary_remote_addr zone=nimbus_login:10m rate=10r/m;
    limit_req_status 429;
    
    server {
        listen 2095 default_server;
        listen [::]:2095 default_server;
        server_name _;

        root /usr/local/nimbus/public;
        index index.php index.html;

        # Security headers
        add_header X-Frame-Options "SAMEORIGIN" always;
        add_header X-Content-Type-Options "nosniff" always;
        add_header X-XSS-Protection "1; mode=block" always;

        client_max_body_size 100M;

        # Custom static error page for rate limiting
        error_page 429 /rate-limit.html;
        location = /rate-limit.html {
            root /usr/local/nimbus/public;
            internal;
        }

        # Apply rate limiting to login endpoint
        location = /login {
            limit_req zone=nimbus_login burst=5 nodelay;
            try_files $uri $uri/ /index.php?$query_string;
        }

        location / {
            try_files $uri $uri/ /index.php?$query_string;
        }

        location ~ \.php$ {
            fastcgi_pass unix:/run/php/nimbus-php-fpm.sock;
            fastcgi_param SCRIPT_FILENAME $realpath_root$fastcgi_script_name;
            include /etc/nginx/fastcgi_params;
            fastcgi_hide_header X-Powered-By;
        }

        # Deny access to sensitive files
        location ~ /\.(?!well-known).* {
            deny all;
        }
    }
}
EOF

# 2. Write isolated PHP-FPM configurations
tee /usr/local/nimbus/php/nimbus-php-fpm.conf > /dev/null << 'EOF'
[global]
pid = /run/php/nimbus-php-fpm.pid
error_log = /usr/local/nimbus/storage/logs/php-fpm.log
include = /usr/local/nimbus/php/pool.d/*.conf
EOF

tee /usr/local/nimbus/php/pool.d/nimbus.conf > /dev/null << 'EOF'
[nimbus]
user = www-data
group = www-data
listen = /run/php/nimbus-php-fpm.sock
listen.owner = www-data
listen.group = www-data
listen.mode = 0660

pm = dynamic
pm.max_children = 10
pm.start_servers = 2
pm.min_spare_servers = 2
pm.max_spare_servers = 5
pm.max_requests = 500

request_terminate_timeout = 300
EOF

# 3. Write systemd service files
tee /etc/systemd/system/nimbus-php-fpm.service > /dev/null << EOF
[Unit]
Description=Nimbus Dedicated PHP-FPM Instance
After=syslog.target network.target

[Service]
Type=simple
PIDFile=/run/php/nimbus-php-fpm.pid
ExecStart=/usr/sbin/php-fpm${PHP_VERSION} -F -y /usr/local/nimbus/php/nimbus-php-fpm.conf
ExecReload=/bin/kill -USR2 \$MAINPID
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

tee /etc/systemd/system/nimbus-nginx.service > /dev/null << 'EOF'
[Unit]
Description=Nimbus Dedicated Nginx Server
After=syslog.target network.target nimbus-php-fpm.service

[Service]
Type=forking
PIDFile=/run/nimbus-nginx.pid
ExecStartPre=/usr/sbin/nginx -t -c /usr/local/nimbus/nginx/nimbus-nginx.conf
ExecStart=/usr/sbin/nginx -c /usr/local/nimbus/nginx/nimbus-nginx.conf
ExecReload=/bin/kill -s HUP $MAINPID
ExecStop=/bin/kill -s QUIT $MAINPID
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

# 4. Enable and start isolated services
systemctl daemon-reload
systemctl enable nimbus-php-fpm.service --now
systemctl enable nimbus-nginx.service --now

# Safeguard symlink for legacy panel configs expecting versioned socket
ln -sf /run/php/nimbus-php-fpm.sock /run/php/php${PHP_VERSION}-fpm-nimbus.sock 2>/dev/null || true

rm -f /etc/nginx/sites-enabled/default

echo -e "${GREEN}[12/12]${NC} Setting permissions..."

# Create required directories if they don't exist
mkdir -p ${NIMBUS_DIR}/storage/logs
mkdir -p ${NIMBUS_DIR}/storage/framework/cache
mkdir -p ${NIMBUS_DIR}/storage/framework/sessions
mkdir -p ${NIMBUS_DIR}/storage/framework/views
mkdir -p ${NIMBUS_DIR}/bootstrap/cache

# Create log file with proper permissions
touch ${NIMBUS_DIR}/storage/logs/laravel.log

# Set proper ownership - www-data owns everything
chown -R ${NIMBUS_USER}:${NIMBUS_USER} ${NIMBUS_DIR}

# Set directory permissions (755 for directories)
# Exclude node_modules as it has its own complex permission structure
find ${NIMBUS_DIR} -path "${NIMBUS_DIR}/node_modules" -prune -o -type d -exec chmod 755 {} \;

# Set file permissions (644 for files)
find ${NIMBUS_DIR} -path "${NIMBUS_DIR}/node_modules" -prune -o -type f -exec chmod 644 {} \;

# Security: Protect panel secrets, encryption keys, and database passwords from world-readability
chmod 600 ${NIMBUS_DIR}/.env 2>/dev/null || true

# Storage and cache need to be fully writable (775)
chmod -R 775 ${NIMBUS_DIR}/storage
chmod -R 775 ${NIMBUS_DIR}/bootstrap/cache
find ${NIMBUS_DIR}/storage -type d -exec chmod 2775 {} \;
find ${NIMBUS_DIR}/bootstrap/cache -type d -exec chmod 2775 {} \;
find ${NIMBUS_DIR}/storage -type f -exec chmod 664 {} \;
find ${NIMBUS_DIR}/bootstrap/cache -type f -exec chmod 664 {} \;

# Ensure log file is writable
chmod 664 ${NIMBUS_DIR}/storage/logs/laravel.log
chown ${NIMBUS_USER}:${NIMBUS_USER} ${NIMBUS_DIR}/storage/logs/laravel.log

# Restore execute bits for required binaries
chmod +x ${NIMBUS_DIR}/artisan
[ -d "${NIMBUS_DIR}/node_modules/.bin" ] && chmod -R +x ${NIMBUS_DIR}/node_modules/.bin

# Install direct Nimbus CLI tools into /usr/local/bin
tee /usr/local/bin/nimbus > /dev/null << 'EOF'
#!/bin/bash
php /usr/local/nimbus/artisan "$@"
EOF
chmod +x /usr/local/bin/nimbus

tee /usr/local/bin/nimbus:reset-admin-password > /dev/null << 'EOF'
#!/bin/bash
php /usr/local/nimbus/artisan nimbus:reset-admin-password "$@"
EOF
chmod +x /usr/local/bin/nimbus:reset-admin-password

tee /usr/local/bin/nimbus:2fa-disable > /dev/null << 'EOF'
#!/bin/bash
php /usr/local/nimbus/artisan nimbus:2fa-disable "$@"
EOF
chmod +x /usr/local/bin/nimbus:2fa-disable

tee /usr/local/bin/nimbus:unban > /dev/null << 'EOF'
#!/bin/bash
php /usr/local/nimbus/artisan nimbus:unban "$@"
EOF
chmod +x /usr/local/bin/nimbus:unban

# Setup /var/www/ directory for hosting websites with multi-tenant ACL support
mkdir -p /var/www
chown ${NIMBUS_USER}:${NIMBUS_USER} /var/www
chmod 775 /var/www

# Configure default ACLs so Nginx (www-data) always has read & execute traverse access
setfacl -m u:${NIMBUS_USER}:rwx /var/www
setfacl -d -m u:${NIMBUS_USER}:rx /var/www
setfacl -m g:${NIMBUS_USER}:rwx /var/www
setfacl -d -m g:${NIMBUS_USER}:rx /var/www

# Setup /etc/nimbus directory for runtime state, isolation markers, and suspended flags
mkdir -p /etc/nimbus/suspended
chown -R ${NIMBUS_USER}:${NIMBUS_USER} /etc/nimbus
chmod 755 /etc/nimbus

if id -u "${PANEL_SYSTEM_USER}" >/dev/null 2>&1 && [ "${PANEL_SYSTEM_USER}" != "${NIMBUS_USER}" ] && [ "${PANEL_SYSTEM_USER}" != "root" ]; then
    usermod -aG ${NIMBUS_USER} "${PANEL_SYSTEM_USER}"
fi

# Setup sudoers for www-data (required for server management)
# NOPASSWD: ALL - panel needs full system access to manage server
tee /etc/sudoers.d/nimbus > /dev/null << 'EOF'
# Nimbus Control Panel - sudo permissions for www-data
# This file grants www-data (web server user) passwordless sudo access
# Required for panel to manage server services, files, and configurations
www-data ALL=(ALL) NOPASSWD: ALL
EOF

chmod 0440 /etc/sudoers.d/nimbus

# Configure PHP-FPM for better performance
PHP_FPM_CONF="/etc/php/${PHP_VERSION}/fpm/pool.d/www.conf"
if [ -f "$PHP_FPM_CONF" ]; then
    sed -i 's/pm = .*/pm = dynamic/' $PHP_FPM_CONF
    sed -i 's/pm.max_children = .*/pm.max_children = 20/' $PHP_FPM_CONF
    sed -i 's/pm.start_servers = .*/pm.start_servers = 4/' $PHP_FPM_CONF
    sed -i 's/pm.min_spare_servers = .*/pm.min_spare_servers = 4/' $PHP_FPM_CONF
    sed -i 's/pm.max_spare_servers = .*/pm.max_spare_servers = 10/' $PHP_FPM_CONF
    sed -i 's/;pm.max_requests = .*/pm.max_requests = 500/' $PHP_FPM_CONF
fi

# Isolated FPM service runs nimbus pool directly.
echo -e "${GREEN}PHP-FPM pool is already running isolated via nimbus-php-fpm.service.${NC}"

# Configure PHP.ini
PHP_INI="/etc/php/${PHP_VERSION}/fpm/php.ini"
sed -i 's/memory_limit = .*/memory_limit = 512M/' $PHP_INI
sed -i 's/upload_max_filesize = .*/upload_max_filesize = 100M/' $PHP_INI
sed -i 's/post_max_size = .*/post_max_size = 100M/' $PHP_INI
sed -i 's/max_execution_time = .*/max_execution_time = 300/' $PHP_INI
sed -i 's/max_input_time = .*/max_input_time = 300/' $PHP_INI
sed -i 's/;opcache.enable=.*/opcache.enable=1/' $PHP_INI
sed -i 's/;opcache.memory_consumption=.*/opcache.memory_consumption=256/' $PHP_INI
sed -i 's/;opcache.max_accelerated_files=.*/opcache.max_accelerated_files=20000/' $PHP_INI

# Configure systemd override for PHP-FPM to allow writing to /usr/local/nimbus and /usr/share/adminer (ProtectSystem protection)
echo -e "${YELLOW}Configuring systemd override for PHP-FPM...${NC}"
mkdir -p /usr/share/adminer
chown -R ${NIMBUS_USER}:${NIMBUS_USER} /usr/share/adminer

# Apply systemd override to all installed PHP-FPM versions
for PHP_DIR in /etc/php/*; do
    if [ -d "${PHP_DIR}/fpm" ]; then
        V=$(basename "${PHP_DIR}")
        mkdir -p "/etc/systemd/system/php${V}-fpm.service.d"
        cat << EOF > "/etc/systemd/system/php${V}-fpm.service.d/nimbus.conf"
[Service]
ReadWritePaths=-${NIMBUS_DIR} -/var/www -/usr/share/adminer -/etc/nginx -/etc/php -/etc/supervisor -/etc/letsencrypt -/etc/postfix -/etc/dovecot -/etc/roundcube -/etc/opendkim -/etc/nimbus
EOF
        echo -e "Applied PHP-FPM write override for PHP version ${V}"
    fi
done

systemctl daemon-reload

# Restart all active PHP-FPM services
for PHP_DIR in /etc/php/*; do
    if [ -d "${PHP_DIR}/fpm" ]; then
        V=$(basename "${PHP_DIR}")
        if systemctl is-active --quiet "php${V}-fpm"; then
            systemctl restart "php${V}-fpm"
            echo -e "Restarted php${V}-fpm"
        fi
    fi
done



# Configure Supervisor for Nimbus Queue Worker
echo -e "${YELLOW}Configuring Nimbus Queue Worker...${NC}"
cat << EOF > /etc/supervisor/conf.d/nimbus-worker.conf
[program:nimbus-worker]
process_name=%(program_name)s_%(process_num)02d
command=php ${NIMBUS_DIR}/artisan queue:work --sleep=3 --tries=3 --max-time=3600
autostart=true
autorestart=true
user=${NIMBUS_USER}
numprocs=1
redirect_stderr=true
stdout_logfile=${NIMBUS_DIR}/storage/logs/worker.log
EOF

supervisorctl reread
supervisorctl update
supervisorctl start nimbus-worker:*

# Configure system cron for Nimbus
echo -e "${YELLOW}Configuring system cron for Nimbus...${NC}"
cat << EOF > /etc/cron.d/nimbus
# Nimbus Control Panel - System Cron
# Runs the Laravel scheduler every minute
* * * * * root cd ${NIMBUS_DIR} && php artisan schedule:run >> /dev/null 2>&1
# Resource Usage History Engine - collects CPU/RAM/Disk metrics every 5 minutes (1-month history)
*/5 * * * * root cd ${NIMBUS_DIR} && php artisan nimbus:collect-metrics >> /dev/null 2>&1
EOF
chmod 644 /etc/cron.d/nimbus
systemctl restart cron || systemctl restart crond || true

# Configure firewall
if [ "$SKIP_EXISTING" = true ] && command -v ufw >/dev/null 2>&1 && ufw status | grep -q "Status: active"; then
    echo -e "${YELLOW}Firewall is already active. Only allowing Nimbus port ${NIMBUS_PORT}...${NC}"
    ufw allow ${NIMBUS_PORT}/tcp
else
    echo -e "${YELLOW}Configuring firewall...${NC}"
    apt-get install -y ufw
    ufw --force reset
    ufw default deny incoming
    ufw default allow outgoing
    ufw allow ssh
    ufw allow 80/tcp
    ufw allow 443/tcp
    ufw allow ${NIMBUS_PORT}/tcp
    ufw --force enable
fi

# Security: Pre-configure Fail2ban with valid capture regexes and activate service
mkdir -p /etc/fail2ban/filter.d
cat << 'EOF' > /etc/fail2ban/filter.d/nimbus.conf
[Definition]
failregex = ^<HOST> -.*"POST .*/login.*" 422.*$
            ^<HOST> -.*"POST .*/login.*" 401.*$
ignoreregex =
EOF
systemctl enable fail2ban 2>/dev/null || true
systemctl restart fail2ban 2>/dev/null || true

# Link global CLI commands
chmod +x "${NIMBUS_DIR}/bin/nimbus" 2>/dev/null || true
chmod +x "${NIMBUS_DIR}/bin/nimbus-rollback" 2>/dev/null || true
ln -sf "${NIMBUS_DIR}/bin/nimbus" /usr/local/bin/nimbus
ln -sf "${NIMBUS_DIR}/bin/nimbus-rollback" /usr/local/bin/nimbus-rollback

# Get server IP
SERVER_IP=$(hostname -I | awk '{print $1}')

echo ""
echo -e "${GREEN}"
echo "╔══════════════════════════════════════════════════════════════╗"
echo "║              NIMBUS INSTALLATION COMPLETE!                   ║"
echo "╚══════════════════════════════════════════════════════════════╝"
echo -e "${NC}"
echo ""
echo -e "${BLUE}Access your panel:${NC}"
echo -e "  URL: ${GREEN}http://${SERVER_IP}:${NIMBUS_PORT}${NC}"
echo ""
echo -e "${BLUE}First-time setup:${NC}"
echo -e "  Create your admin account at the URL above"
echo ""
echo -e "${BLUE}Database credentials (saved to .credentials):${NC}"
if [ "$SKIP_EXISTING" = false ]; then
    echo -e "  ${DB_ENGINE^} Root Password: ${YELLOW}${MYSQL_ROOT_PASS}${NC}"
else
    echo -e "  ${DB_ENGINE^} Admin User:   ${YELLOW}${DB_ROOT_USER}${NC}"
    echo -e "  ${DB_ENGINE^} Auth Mode:    ${YELLOW}${DB_AUTH_MODE}${NC}"
fi
echo -e "  Nimbus Database:     ${YELLOW}SQLite (Isolated)${NC}"
echo ""
echo -e "${BLUE}Important paths:${NC}"
echo -e "  Sites:  /var/www/"
echo -e "  Nginx:  /etc/nginx/sites-available/"
echo -e "  Git/Queue User: ${PANEL_SYSTEM_USER}"
echo ""
echo -e "${BLUE}Services & Security Stack installed:${NC}"
echo -e "  ✓ Nginx (Reverse Proxy & Virtual Hosts)"
echo -e "  ✓ PHP ${PHP_VERSION}-FPM (Multi-Version & Isolated Pools)"
echo -e "  ✓ MariaDB Database Engine"
echo -e "  ✓ Redis In-Memory Cache & Key-Value Store"
echo -e "  ✓ Certbot & Automated Let's Encrypt SSL"
echo -e "  ✓ Composer & Node.js ${NODE_VERSION}"
echo -e "  ✓ Supervisor (Queue Workers & Background Daemons)"
echo -e "  ✓ UFW Firewall & Fail2Ban (Nimbus Shield)"
echo -e "  ✓ Multi-Tenant ACL & Process Isolation"
echo -e "  ✓ SQLite (Isolated Panel Database)"
echo ""

# Save credentials to file
tee ${NIMBUS_DIR}/.credentials > /dev/null << EOF
# Nimbus Control Panel - Credentials
# Generated on $(date)
# KEEP THIS FILE SECURE!

DB_ENGINE=${DB_ENGINE}
DB_ROOT_USER=${DB_ROOT_USER}
DB_AUTH_MODE=${DB_AUTH_MODE}
MYSQL_ROOT_PASSWORD=$([ "$SKIP_EXISTING" = false ] && printf '%s' "${MYSQL_ROOT_PASS}")
NIMBUS_DB_TYPE=sqlite
EOF
chmod 600 ${NIMBUS_DIR}/.credentials

echo -e "${YELLOW}⚠️  IMPORTANT: Save the credentials above in a secure location!${NC}"
if [ "${PANEL_SYSTEM_USER}" != "root" ] && [ "${PANEL_SYSTEM_USER}" != "${NIMBUS_USER}" ]; then
    echo -e "${YELLOW}⚠️  ${PANEL_SYSTEM_USER} was added to the ${NIMBUS_USER} group. Start a new shell session before using manual git or queue commands as that user.${NC}"
fi
echo ""
echo -e "${GREEN}Installation complete! Enjoy Nimbus Control Panel!${NC}"
echo ""
