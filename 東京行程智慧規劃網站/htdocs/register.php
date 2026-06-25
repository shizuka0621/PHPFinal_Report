<?php
require_once __DIR__ . '/auth.php';

$error = '';
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $username = trim($_POST['username'] ?? '');
    $email = trim($_POST['email'] ?? '');
    $password = (string)($_POST['password'] ?? '');

    $usernameLength = function_exists('mb_strlen') ? mb_strlen($username) : strlen($username);
    $passwordLength = function_exists('mb_strlen') ? mb_strlen($password) : strlen($password);

    if ($usernameLength < 3 || !filter_var($email, FILTER_VALIDATE_EMAIL) || $passwordLength < 4) {
        $error = '請輸入至少 3 個字的帳號、正確 Email，密碼至少 4 碼';
    } else {
        try {
            $stmt = db()->prepare('INSERT INTO users (username, email, password_hash, role, created_at) VALUES (?, ?, ?, "user", NOW())');
            $stmt->execute([$username, $email, password_hash($password, PASSWORD_DEFAULT)]);
            $userId = (int)db()->lastInsertId();
            log_activity($userId, '註冊帳號');
            $_SESSION['user_id'] = $userId;
            header('Location: ' . app_url('quiz.php'));
            exit;
        } catch (PDOException $e) {
            $error = '帳號或 Email 已被使用';
        }
    }
}
?>
<!doctype html>
<html lang="zh-Hant">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>註冊 - <?= APP_NAME ?></title>
    <link rel="stylesheet" href="assets/css/style.css?v=20260624bg2">
</head>
<body class="auth-page">
<main class="auth-shell">
    <a class="brand" href="index.php">TokyoPlan</a>
    <form class="panel form-panel" method="post">
        <h1>註冊</h1>
        <?php if ($error): ?><div class="alert"><?= e($error) ?></div><?php endif; ?>
        <label>帳號<input name="username" required autocomplete="username"></label>
        <label>Email<input name="email" type="email" required autocomplete="email"></label>
        <label>密碼<input name="password" type="password" required autocomplete="new-password"></label>
        <button class="button primary full" type="submit">建立帳號</button>
        <p>已有帳號？ <a href="login.php">登入</a></p>
    </form>
</main>
</body>
</html>
