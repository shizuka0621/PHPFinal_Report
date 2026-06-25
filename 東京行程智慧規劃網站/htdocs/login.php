<?php
require_once __DIR__ . '/auth.php';

$error = '';
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $account = trim($_POST['account'] ?? '');
    $password = (string)($_POST['password'] ?? '');

    $stmt = db()->prepare('SELECT * FROM users WHERE username = ? OR email = ? LIMIT 1');
    $stmt->execute([$account, $account]);
    $user = $stmt->fetch();

    if ($user && password_verify($password, $user['password_hash'])) {
        login_user($user);
        header('Location: ' . app_url($user['role'] === 'admin' ? 'admin.php' : (user_has_preferences((int)$user['id']) ? 'dashboard.php' : 'quiz.php')));
        exit;
    }
    $error = '帳號或密碼不正確';
}
?>
<!doctype html>
<html lang="zh-Hant">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>登入 - <?= APP_NAME ?></title>
    <link rel="stylesheet" href="assets/css/style.css?v=20260624bg2">
</head>
<body class="auth-page">
<main class="auth-shell">
    <a class="brand" href="index.php">TokyoPlan</a>
    <form class="panel form-panel" method="post">
        <h1>登入</h1>
        <?php if ($error): ?><div class="alert"><?= e($error) ?></div><?php endif; ?>
        <label>帳號或 Email<input name="account" required autocomplete="username"></label>
        <label>密碼<input name="password" type="password" required autocomplete="current-password"></label>
        <button class="button primary full" type="submit">登入</button>
        <p class="muted">測試管理者：admin / 0000，一般使用者：demo / 1234</p>
        <p>還沒有帳號？ <a href="register.php">註冊</a></p>
    </form>
</main>
</body>
</html>

