<?php
require_once __DIR__ . '/planner.php';
$user = require_login();
if ($user['role'] === 'admin') {
    header('Location: ' . app_url('admin.php'));
    exit;
}

if ($_SERVER['REQUEST_METHOD'] === 'POST' && ($_POST['action'] ?? '') === 'delete_itinerary') {
    $deleteId = (int)($_POST['itinerary_id'] ?? 0);
    $target = $deleteId ? get_user_itinerary((int)$user['id'], $deleteId) : null;

    if ($target) {
        $stmt = db()->prepare('DELETE FROM itineraries WHERE id = ? AND user_id = ?');
        $stmt->execute([$deleteId, (int)$user['id']]);
        log_activity((int)$user['id'], '刪除自己的行程');
    }

    header('Location: ' . app_url('my_itineraries.php'));
    exit;
}

$itineraries = user_itineraries((int)$user['id']);
$selectedId = (int)($_GET['id'] ?? ($itineraries[0]['id'] ?? 0));
$selected = $selectedId ? get_user_itinerary((int)$user['id'], $selectedId) : null;
?>
<!doctype html>
<html lang="zh-Hant">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>我的行程 - <?= APP_NAME ?></title>
    <link rel="stylesheet" href="assets/css/style.css?v=20260624bg2">
</head>
<body>
<header class="site-header">
    <a class="brand" href="index.php">TokyoPlan</a>
    <nav>
        <a href="dashboard.php">行程</a>
        <a href="my_itineraries.php">我的行程</a>
        <a href="quiz.php">重做測驗</a>
        <a href="logout.php">登出</a>
    </nav>
</header>

<main class="page">
    <div class="page-title">
        <p class="eyebrow">Saved itineraries</p>
        <h1>我的行程</h1>
    </div>

    <section class="itinerary-history">
        <aside class="history-list">
            <?php if (!$itineraries): ?>
                <article class="panel empty-state">目前還沒有行程。</article>
            <?php endif; ?>
            <?php foreach ($itineraries as $row): ?>
                <a class="history-card <?= (int)$row['id'] === $selectedId ? 'active' : '' ?>" href="my_itineraries.php?id=<?= (int)$row['id'] ?>">
                    <strong><?= e($row['title']) ?></strong>
                    <span><?= (int)$row['days'] ?> 天 · <?= (int)$row['spot_count'] ?> 個景點</span>
                    <small><?= $row['status'] === 'active' ? '目前編輯中' : '歷史版本' ?> · <?= e($row['updated_at']) ?></small>
                </a>
            <?php endforeach; ?>
        </aside>

        <section class="history-detail">
            <?php if ($selected): ?>
                <div class="history-heading">
                    <div>
                        <p class="eyebrow"><?= e($selected['status']) ?></p>
                        <h2><?= e($selected['title']) ?></h2>
                    </div>
                    <div class="history-actions">
                        <?php if ($selected['status'] === 'active'): ?>
                            <a class="button primary" href="dashboard.php">繼續編輯</a>
                        <?php endif; ?>
                        <a class="button secondary" href="analysis.php?id=<?= (int)$selected['id'] ?>">分析</a>
                        <a class="button primary" href="<?= e(app_url('send_itinerary.php')) ?>?id=<?= (int)$selected['id'] ?>">傳送行程</a>
                        <form method="post" onsubmit="return confirm('確定要刪除這份行程嗎？刪除後無法復原。');">
                            <input type="hidden" name="action" value="delete_itinerary">
                            <input type="hidden" name="itinerary_id" value="<?= (int)$selected['id'] ?>">
                            <button class="button danger-button" type="submit">刪除行程</button>
                        </form>
                    </div>
                </div>

                <?php for ($day = 1; $day <= (int)$selected['days']; $day++): ?>
                    <?php $dayItems = itinerary_items((int)$selected['id'], $day); ?>
                    <section class="panel history-day">
                        <h3>Day <?= $day ?></h3>
                        <?php foreach ($dayItems as $item): ?>
                            <article class="history-item">
                                <time><?= e($item['planned_time'] ?: '--:--') ?></time>
                                <div>
                                    <strong><?= e($item['name']) ?></strong>
                                    <span><?= e($item['area']) ?> · <?= e($item['category']) ?> · 評分 <?= e((string)$item['rating']) ?></span>
                                </div>
                            </article>
                        <?php endforeach; ?>
                    </section>
                <?php endfor; ?>
            <?php else: ?>
                <article class="panel empty-state">選擇左側行程後可查看內容。</article>
            <?php endif; ?>
        </section>
    </section>
</main>
</body>
</html>
