<?php
declare(strict_types=1);

require_once __DIR__ . '/db.php';

if (session_status() !== PHP_SESSION_ACTIVE) {
    session_start();
}

function current_user(): ?array
{
    if (empty($_SESSION['user_id'])) {
        return null;
    }

    $stmt = db()->prepare('SELECT id, username, email, role, created_at FROM users WHERE id = ?');
    $stmt->execute([$_SESSION['user_id']]);
    $user = $stmt->fetch();

    if (!$user) {
        session_destroy();
        return null;
    }

    return $user;
}

function require_login(): array
{
    $user = current_user();
    if (!$user) {
        header('Location: ' . app_url('login.php'));
        exit;
    }
    return $user;
}

function require_admin(): array
{
    $user = require_login();
    if ($user['role'] !== 'admin') {
        header('Location: ' . app_url('dashboard.php'));
        exit;
    }
    return $user;
}

function login_user(array $user): void
{
    $_SESSION['user_id'] = (int)$user['id'];
    log_activity((int)$user['id'], '登入系統');
}

function logout_user(): void
{
    if (!empty($_SESSION['user_id'])) {
        log_activity((int)$_SESSION['user_id'], '登出系統');
    }
    $_SESSION = [];
    session_destroy();
}

function log_activity(?int $userId, string $message): void
{
    $stmt = db()->prepare('INSERT INTO activities (user_id, message, created_at) VALUES (?, ?, NOW())');
    $stmt->execute([$userId, $message]);
}

function user_has_preferences(int $userId): bool
{
    $stmt = db()->prepare('SELECT COUNT(*) FROM user_preferences WHERE user_id = ?');
    $stmt->execute([$userId]);
    return (int)$stmt->fetchColumn() > 0;
}

