<?php
// Builds the two files the app expects but git doesn't contain (.env, config/jitsi.php)
// from real environment variables. Runs on every container start.

$app = '/var/www/html';

$required = ['DB_HOST', 'DB_PORT', 'DB_NAME', 'DB_USER', 'DB_PASS',
             'CLOUDINARY_CLOUD_NAME', 'CLOUDINARY_API_KEY', 'CLOUDINARY_API_SECRET',
             'MAIL_USERNAME', 'MAIL_PASS'];

$lines = [];
$missing = [];
foreach ($required as $key) {
    $val = getenv($key);
    if ($val === false || $val === '') {
        $missing[] = $key;
        $val = '';
    }
    // Config.php reads one KEY=VALUE per line, so values must be single-line.
    $lines[] = $key . '=' . str_replace(["\r", "\n"], '', $val);
}
if ($missing) {
    fwrite(STDERR, "[workhub] WARNING: unset env vars: " . implode(', ', $missing) . "\n");
}
file_put_contents("$app/.env", implode("\n", $lines) . "\n");

// JaaS (video meetings). PRIVATE_KEY may be passed with literal "\n" sequences.
$appId = getenv('JAAS_APP_ID') ?: '';
$keyId = getenv('JAAS_API_KEY_ID') ?: '';
$key   = str_replace('\n', "\n", getenv('JAAS_PRIVATE_KEY') ?: '');
if (($file = getenv('JAAS_PRIVATE_KEY_FILE')) && is_readable($file)) {
    $key = file_get_contents($file);   // e.g. Docker/Render secret file
}

$php  = "<?php\n";
$php .= "define('JAAS_APP_ID', " . var_export($appId, true) . ");\n";
$php .= "define('JAAS_API_KEY_ID', " . var_export($keyId, true) . ");\n";
$php .= "define('JAAS_PRIVATE_KEY', " . var_export($key, true) . ");\n";
file_put_contents("$app/config/jitsi.php", $php);

if (!$appId) {
    fwrite(STDERR, "[workhub] NOTE: JAAS_* not set - video meetings will not work.\n");
}

foreach (["$app/.env", "$app/config/jitsi.php"] as $f) {
    chown($f, 'www-data');
    chmod($f, 0640);
}