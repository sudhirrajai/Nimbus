<?php

namespace App\Http\Controllers;

use App\Models\Setting;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Facades\Log;

class PanelDomainController extends Controller
{
    /**
     * Set a custom domain for the Nimbus Panel
     */
    public function setup(Request $request)
    {
        $request->validate([
            'domain' => 'required|string|max:253',
            'install_ssl' => 'boolean',
            'allow_ip_access' => 'boolean',
        ]);

        $domain = $this->normalizeDomain((string) $request->input('domain'));
        $installSsl = (bool) $request->input('install_ssl', true);
        $allowIpAccess = (bool) $request->input('allow_ip_access', true);

        // Security validation
        if (!$this->isValidDomain($domain)) {
            return response()->json(['success' => false, 'message' => 'Invalid domain name'], 400);
        }

        // Prevent collision with an existing hosted website vhost
        $conflictingVhost = "/etc/nginx/sites-enabled/{$domain}";
        if (file_exists($conflictingVhost) && basename((string) realpath($conflictingVhost)) !== 'nimbus_panel') {
            return response()->json([
                'success' => false,
                'message' => "Domain {$domain} is already configured as a website in Nginx. Please use a dedicated domain or subdomain for the Nimbus panel.",
            ], 422);
        }

        try {
            // 1. Create Nginx Configuration
            $this->createNginxConfig($domain);

            // 2. Install SSL with Certbot if requested
            if ($installSsl) {
                $this->installSsl($domain);
            }

            // 3. Update .env APP_URL
            $this->updateEnvUrl($domain, $installSsl);

            // 4. Save settings to DB
            Setting::updateOrCreate(['key' => 'panel_domain'], ['value' => $domain]);
            Setting::updateOrCreate(['key' => 'panel_ssl'], ['value' => $installSsl ? '1' : '0']);
            Setting::updateOrCreate(['key' => 'allow_ip_access'], ['value' => $allowIpAccess ? '1' : '0']);

            $protocol = $installSsl ? 'https' : 'http';

            return response()->json([
                'success' => true,
                'message' => "Panel domain configured successfully. You can now access Nimbus at {$protocol}://{$domain}",
            ]);
        } catch (\Exception $e) {
            Log::error('Panel Domain Setup Failed: ' . $e->getMessage());

            return response()->json([
                'success' => false,
                'message' => 'Setup failed: ' . $e->getMessage(),
            ], 500);
        }
    }

    /**
     * Normalize user input to a bare lowercase domain/subdomain.
     */
    private function normalizeDomain(string $rawDomain): string
    {
        $domain = strtolower(trim($rawDomain));
        $domain = preg_replace('#^https?://#i', '', $domain) ?? $domain;
        $domain = explode('/', $domain, 2)[0];
        $domain = explode(':', $domain, 2)[0];

        return rtrim($domain, '.');
    }

    /**
     * Create the Nginx vhost for the panel
     */
    private function createNginxConfig($domain)
    {
        $panelPath = File::isDirectory(public_path()) ? public_path() : '/usr/local/nimbus/public';
        $configPath = '/etc/nginx/sites-available/nimbus_panel';
        $enabledPath = '/etc/nginx/sites-enabled/nimbus_panel';
        $socket = $this->resolvePhpFpmSocket();
        $ipv6Listen = File::exists('/proc/net/if_inet6') ? "\n    listen [::]:80;" : '';

        $configContent = "server {
    listen 80;{$ipv6Listen}
    server_name {$domain};
    root {$panelPath};

    # Server tokens & information disclosure
    server_tokens off;

    index index.php index.html;

    # Max upload size (matches panel file manager / DB import needs)
    client_max_body_size 2048M;

    # Security headers
    add_header X-Frame-Options \"SAMEORIGIN\" always;
    add_header X-Content-Type-Options \"nosniff\" always;
    add_header X-XSS-Protection \"1; mode=block\" always;
    add_header Referrer-Policy \"strict-origin-when-cross-origin\" always;

    location / {
        try_files \$uri \$uri/ /index.php?\$query_string;
    }

    location ~ \\.php$ {
        fastcgi_pass unix:{$socket};
        fastcgi_param SCRIPT_FILENAME \$realpath_root\$fastcgi_script_name;
        include fastcgi_params;
        fastcgi_read_timeout 300;
        fastcgi_hide_header X-Powered-By;
    }

    # Deny access to sensitive backups, logs, and database dumps
    location ~* \\.(bak|config|sql|ini|log|sh|inc|swp|dist)$ {
        deny all;
    }

    # Deny access to hidden files except Let's Encrypt ACME challenges
    location ~ /\\.(?!well-known).* {
        deny all;
    }
}
";

        $hadExisting = file_exists($configPath);
        $hadEnabled = file_exists($enabledPath) || is_link($enabledPath);
        $tempFile = tempnam(sys_get_temp_dir(), 'nimbus_vhost');
        $backupFile = null;

        try {
            if ($hadExisting) {
                $backupFile = tempnam(sys_get_temp_dir(), 'nimbus_vhost_bak');
                $this->executeSudo('cp ' . escapeshellarg($configPath) . ' ' . escapeshellarg($backupFile));
            }

            File::put($tempFile, $configContent);

            // Move to Nginx sites-available using sudo
            $this->executeSudo('cp ' . escapeshellarg($tempFile) . ' ' . escapeshellarg($configPath));
            $this->executeSudo('chmod 644 ' . escapeshellarg($configPath));
            $this->executeSudo('ln -sf ' . escapeshellarg($configPath) . ' ' . escapeshellarg($enabledPath));

            // Test and reload Nginx
            $this->executeSudo('nginx -t');
            $this->executeSudo('systemctl reload nginx');
        } catch (\Exception $e) {
            // Roll back on nginx test/reload failure
            try {
                if ($backupFile && file_exists($backupFile)) {
                    $this->executeSudo('cp ' . escapeshellarg($backupFile) . ' ' . escapeshellarg($configPath));
                    $this->executeSudo('chmod 644 ' . escapeshellarg($configPath));
                } elseif (!$hadExisting) {
                    if (!$hadEnabled) {
                        @exec('sudo rm -f ' . escapeshellarg($enabledPath));
                    }
                    @exec('sudo rm -f ' . escapeshellarg($configPath));
                }
            } catch (\Exception $rollbackException) {
                Log::warning('Failed to roll back nimbus_panel Nginx config: ' . $rollbackException->getMessage());
            }

            throw $e;
        } finally {
            if ($tempFile && file_exists($tempFile)) {
                @unlink($tempFile);
            }
            if ($backupFile && file_exists($backupFile)) {
                @unlink($backupFile);
            }
        }
    }

    /**
     * Resolve the active Nimbus PHP-FPM Unix socket path
     */
    private function resolvePhpFpmSocket(): string
    {
        $phpVersion = PHP_MAJOR_VERSION . '.' . PHP_MINOR_VERSION;

        if (!file_exists('/run/php/nimbus-php-fpm.sock')) {
            @exec('sudo systemctl start nimbus-php-fpm 2>&1');
        }

        $candidates = [
            '/run/php/nimbus-php-fpm.sock',
            '/var/run/php/nimbus-php-fpm.sock',
            "/run/php/php{$phpVersion}-fpm-nimbus.sock",
            "/var/run/php/php{$phpVersion}-fpm-nimbus.sock",
            "/run/php/php{$phpVersion}-fpm.sock",
            "/var/run/php/php{$phpVersion}-fpm.sock",
        ];

        foreach ($candidates as $candidate) {
            if (file_exists($candidate)) {
                return $candidate;
            }
        }

        $systemSockets = glob('/run/php/php*-fpm.sock') ?: [];
        if (!empty($systemSockets)) {
            rsort($systemSockets);
            return $systemSockets[0];
        }

        return '/run/php/nimbus-php-fpm.sock';
    }

    /**
     * Install SSL using Certbot
     */
    private function installSsl($domain)
    {
        $certbotBin = trim((string) shell_exec('which certbot 2>/dev/null'));
        if ($certbotBin === '') {
            foreach (['/usr/bin/certbot', '/snap/bin/certbot'] as $path) {
                if (file_exists($path)) {
                    $certbotBin = $path;
                    break;
                }
            }
        }

        if ($certbotBin === '') {
            throw new \Exception('Certbot is not installed on the server.');
        }

        // Run certbot (non-interactive, automatic redirect, reuse unexpired certs)
        $this->executeSudo(escapeshellarg($certbotBin) . ' --nginx -d ' . escapeshellarg($domain) . ' --non-interactive --agree-tos --register-unsafely-without-email --redirect --keep-until-expiring');

        // Re-attach existing certificate if Certbot kept the unexpired cert without editing the rewritten vhost
        $configPath = '/etc/nginx/sites-available/nimbus_panel';
        $vhostContent = File::exists($configPath) ? File::get($configPath) : '';
        if (!str_contains($vhostContent, 'ssl_certificate')) {
            $this->executeSudo(escapeshellarg($certbotBin) . ' install --cert-name ' . escapeshellarg($domain) . ' --nginx --non-interactive --redirect');
            $this->executeSudo('systemctl reload nginx');
        }
    }

    /**
     * Update the APP_URL in .env
     */
    private function updateEnvUrl($domain, $isSsl)
    {
        $protocol = $isSsl ? 'https' : 'http';
        $newUrl = "{$protocol}://{$domain}";
        $envPath = base_path('.env');

        if (File::exists($envPath)) {
            $content = File::get($envPath);
            if (preg_match('/^APP_URL=.*$/m', $content)) {
                $content = preg_replace('/^APP_URL=.*$/m', "APP_URL={$newUrl}", $content);
            } else {
                $content = rtrim($content, "\r\n") . "\nAPP_URL={$newUrl}\n";
            }
            File::put($envPath, $content);
        }

        if (file_exists(base_path('bootstrap/cache/config.php'))) {
            Artisan::call('config:clear');
        }
    }

    private function isValidDomain($domain)
    {
        return !filter_var($domain, FILTER_VALIDATE_IP)
            && (bool) preg_match('/^(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,}$/', $domain);
    }

    private function executeSudo($command)
    {
        $output = [];
        $returnCode = 0;
        exec("sudo $command 2>&1", $output, $returnCode);

        if ($returnCode !== 0) {
            throw new \Exception('Command failed: ' . implode("\n", $output));
        }

        return $output;
    }
}
