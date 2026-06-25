<?php
declare(strict_types=1);

date_default_timezone_set('Asia/Taipei');

if (!function_exists('env_value')) {
    function env_value(string $key, string $default = ''): string
    {
        $value = getenv($key);
        return $value === false || $value === '' ? $default : $value;
    }
}

define('DB_HOST', env_value('TOKYO_DB_HOST', 'sql207.infinityfree.com'));
define('DB_NAME', env_value('TOKYO_DB_NAME', 'if0_42202874_tokyo_trip'));
define('DB_USER', env_value('TOKYO_DB_USER', 'if0_42202874'));
define('DB_PASS', env_value('TOKYO_DB_PASS', '06210502'));
define('DB_CHARSET', env_value('TOKYO_DB_CHARSET', 'utf8mb4'));

define('APP_NAME', '東京行程智慧規劃網站');
