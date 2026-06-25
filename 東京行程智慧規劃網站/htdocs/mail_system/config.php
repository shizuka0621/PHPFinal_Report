<?php
declare(strict_types=1);

require_once dirname(__DIR__) . '/config.php';

define('SMTP_HOST', env_value('TOKYO_SMTP_HOST', 'smtp.gmail.com'));
define('SMTP_PORT', (int)env_value('TOKYO_SMTP_PORT', '465'));
define('SMTP_FROM_NAME', env_value('TOKYO_SMTP_FROM_NAME', 'MailBlast 系統'));

function getDB(): PDO
{
    static $pdo = null;
    if ($pdo instanceof PDO) {
        return $pdo;
    }

    $dsn = 'mysql:host=' . DB_HOST . ';dbname=' . DB_NAME . ';charset=' . DB_CHARSET;
    $pdo = new PDO($dsn, DB_USER, DB_PASS, [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
    ]);

    return $pdo;
}
