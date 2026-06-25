<?php
require_once __DIR__ . '/auth.php';
$user = current_user();
?>
<!doctype html>
<html lang="zh-Hant">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title><?= APP_NAME ?></title>
    <link rel="stylesheet" href="assets/css/style.css?v=20260624bg2">
</head>
<body>
<header class="site-header">
    <a class="brand" href="index.php">TokyoPlan</a>
    <nav>
        <a href="index.php">首頁</a>
        <a href="<?= $user ? 'dashboard.php' : 'login.php' ?>">開始規劃</a>
        <?php if ($user): ?>
            <?php if ($user['role'] === 'admin'): ?><a href="admin.php">後台</a><?php endif; ?>
            <a href="logout.php">登出</a>
        <?php else: ?>
            <a href="login.php">登入</a>
            <a class="nav-strong" href="register.php">註冊</a>
        <?php endif; ?>
    </nav>
</header>

<main>
    <section class="hero">
        <div class="hero-content">
            <p class="eyebrow">Tokyo smart itinerary planner</p>
            <h1>東京行程智慧規劃</h1>
            <p>用旅遊人格、預算、步數與景點距離，快速產生可以實際調整的東京自由行。</p>
            <div class="hero-actions">
                <a class="button primary" href="<?= $user ? 'dashboard.php' : 'register.php' ?>">開始規劃</a>
                <a class="button ghost" href="login.php">已有帳號</a>
            </div>
        </div>
    </section>

    <section class="feature-band">
        <div class="section-grid">
            <article>
                <span>01</span>
                <h2>旅遊人格測驗</h2>
                <p>以 8 題選擇題判斷購物型、文化型、自然型或輕鬆型旅遊風格。</p>
            </article>
            <article>
                <span>02</span>
                <h2>自動生成行程</h2>
                <p>依照天數、預算、步數、近郊設定與排除分類，建立每日景點列表。</p>
            </article>
            <article>
                <span>03</span>
                <h2>附近景點推薦</h2>
                <p>根據當天行程中心點計算距離，推薦順路可加入的景點。</p>
            </article>
            <article>
                <span>04</span>
                <h2>後台管理</h2>
                <p>管理者可以維護景點、查看使用者與檢查行程資料。</p>
            </article>
        </div>
    </section>
</main>
</body>
</html>

