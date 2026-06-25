<?php
require_once __DIR__ . '/planner.php';
$user = require_login();

$questions = [
    '早上的第一站你偏好？' => ['culture' => '寺廟或歷史街區', 'shopping' => '商圈與百貨', 'nature' => '公園散步', 'relaxed' => '咖啡店慢慢開始'],
    '旅行中最想保留的時間？' => ['shopping' => '逛街採買', 'culture' => '博物館與展覽', 'nature' => '河岸或庭園', 'relaxed' => '下午茶與休息'],
    '看到排隊名店時你會？' => ['relaxed' => '看人潮再決定', 'shopping' => '願意排熱門店', 'culture' => '先找附近文化點', 'nature' => '換成戶外景點'],
    '一天步數比較能接受？' => ['relaxed' => '少一點舒服就好', 'culture' => '中等，重點是內容', 'shopping' => '可以多走逛商店', 'nature' => '越能散步越好'],
    '晚上最想安排？' => ['shopping' => '夜間商圈', 'culture' => '展望台或建築', 'relaxed' => '餐廳和甜點', 'nature' => '河邊夜景'],
    '你比較想避開？' => ['nature' => '室內行程太多', 'relaxed' => '行程太趕', 'shopping' => '景點太冷門', 'culture' => '只剩購物'],
    '如果加近郊，你希望是？' => ['nature' => '鎌倉或橫濱散步', 'culture' => '老街與神社', 'shopping' => 'Outlet 或大型商場', 'relaxed' => '半日輕鬆來回'],
    '最符合你的旅行關鍵字？' => ['culture' => '故事感', 'shopping' => '熱門感', 'nature' => '空氣感', 'relaxed' => '舒適感'],
];

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $scores = ['culture' => 0, 'shopping' => 0, 'nature' => 0, 'relaxed' => 0];
    foreach ($_POST['answers'] ?? [] as $answer) {
        if (isset($scores[$answer])) {
            $scores[$answer]++;
        }
    }
    arsort($scores);
    $personality = array_key_first($scores) ?: 'balanced';

    $stmt = db()->prepare('INSERT INTO quiz_results (user_id, personality, answers_json, created_at) VALUES (?, ?, ?, NOW())');
    $stmt->execute([(int)$user['id'], $personality, json_encode($_POST['answers'] ?? [], JSON_UNESCAPED_UNICODE)]);

    upsert_preferences((int)$user['id'], [
        'personality' => $personality,
        'days' => 3,
        'daily_budget' => 6000,
        'daily_steps' => $personality === 'relaxed' ? 9000 : 12000,
        'travelers' => 2,
        'include_suburbs' => $personality === 'nature' ? 1 : 0,
        'transport' => 'metro',
        'excluded_categories' => [],
        'interests' => personality_categories($personality),
    ]);
    generate_itinerary((int)$user['id']);
    header('Location: ' . app_url('dashboard.php?result=' . $personality));
    exit;
}
?>
<!doctype html>
<html lang="zh-Hant">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>旅遊人格測驗 - <?= APP_NAME ?></title>
    <link rel="stylesheet" href="assets/css/style.css?v=20260624bg2">
</head>
<body>
<header class="site-header">
    <a class="brand" href="index.php">TokyoPlan</a>
    <nav><a href="dashboard.php">Dashboard</a><a href="logout.php">登出</a></nav>
</header>
<main class="page">
    <form class="quiz-form" method="post">
        <div class="page-title">
            <p class="eyebrow">Travel personality</p>
            <h1>旅遊人格測驗</h1>
        </div>
        <?php $index = 0; foreach ($questions as $question => $options): $index++; ?>
            <section class="panel question">
                <h2><?= $index ?>. <?= e($question) ?></h2>
                <div class="option-grid">
                    <?php foreach ($options as $value => $label): ?>
                        <label class="choice">
                            <input type="radio" name="answers[<?= $index ?>]" value="<?= e($value) ?>" required>
                            <span><?= e($label) ?></span>
                        </label>
                    <?php endforeach; ?>
                </div>
            </section>
        <?php endforeach; ?>
        <button class="button primary submit-large" type="submit">完成測驗並產生行程</button>
    </form>
</main>
</body>
</html>

