<?php
require_once __DIR__ . '/planner.php';

$user = require_login();
if ($user['role'] === 'admin') {
    header('Location: ' . app_url('admin.php?section=analytics'));
    exit;
}

$itineraryId = (int)($_GET['id'] ?? 0);
$itinerary = $itineraryId > 0
    ? get_user_itinerary((int)$user['id'], $itineraryId)
    : ensure_itinerary((int)$user['id']);

if (!$itinerary) {
    http_response_code(404);
    echo '找不到可分析的行程。';
    exit;
}

$prefs = get_preferences((int)$user['id']);
$days = (int)$itinerary['days'];
$categoryCounts = [];
$areaCounts = [];
$dayRows = [['天數', '停留時間', '移動時間']];
$costRows = [['天數', '預估花費']];
$stepRows = [['天數', '預估步數']];
$totalCost = 0;
$totalStay = 0;
$totalTravel = 0;
$totalSteps = 0;
$totalSpots = 0;

for ($day = 1; $day <= $days; $day++) {
    $items = itinerary_items((int)$itinerary['id'], $day);
    $stats = day_stats($items, $prefs);
    $totalCost += (int)$stats['cost'];
    $totalStay += (int)$stats['minutes'];
    $totalTravel += (int)$stats['travel_minutes'];
    $totalSteps += (int)$stats['steps'];
    $totalSpots += count($items);

    $dayRows[] = ['Day ' . $day, round((int)$stats['minutes'] / 60, 1), round((int)$stats['travel_minutes'] / 60, 1)];
    $costRows[] = ['Day ' . $day, (int)$stats['cost']];
    $stepRows[] = ['Day ' . $day, (int)$stats['steps']];

    foreach ($items as $item) {
        $category = (string)$item['category'];
        $area = (string)$item['area'];
        $categoryCounts[$category] = ($categoryCounts[$category] ?? 0) + 1;
        $areaCounts[$area] = ($areaCounts[$area] ?? 0) + 1;
    }
}

arsort($categoryCounts);
arsort($areaCounts);

$categoryRows = [['分類', '景點數']];
foreach ($categoryCounts as $category => $count) {
    $categoryRows[] = [$category, (int)$count];
}
if (count($categoryRows) === 1) {
    $categoryRows[] = ['尚無景點', 1];
}

$areaRows = [['區域', '景點數']];
foreach (array_slice($areaCounts, 0, 10, true) as $area => $count) {
    $areaRows[] = [$area, (int)$count];
}
if (count($areaRows) === 1) {
    $areaRows[] = ['尚無景點', 1];
}
?>
<!doctype html>
<html lang="zh-Hant">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>行程分析 - <?= APP_NAME ?></title>
    <link rel="stylesheet" href="assets/css/style.css?v=20260624bg2">
    <script src="https://www.gstatic.com/charts/loader.js"></script>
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
    <div class="page-title action-title">
        <div>
            <p class="eyebrow">Trip analytics</p>
            <h1><?= e($itinerary['title']) ?></h1>
        </div>
        <div class="title-actions">
            <a class="button secondary" href="<?= e(app_url('send_itinerary.php')) ?>?id=<?= (int)$itinerary['id'] ?>">傳送行程</a>
            <a class="button primary" href="<?= $itinerary['status'] === 'active' ? 'dashboard.php' : 'my_itineraries.php?id=' . (int)$itinerary['id'] ?>">返回行程</a>
        </div>
    </div>

    <section class="stats-grid">
        <article class="stat"><span>總景點</span><strong><?= $totalSpots ?></strong><small><?= $days ?> 天行程</small></article>
        <article class="stat"><span>預估花費</span><strong>¥<?= number_format($totalCost) ?></strong><small>平均每天 ¥<?= number_format((int)round($totalCost / max(1, $days))) ?></small></article>
        <article class="stat"><span>總行程時間</span><strong><?= round(($totalStay + $totalTravel) / 60, 1) ?>h</strong><small>停留 <?= round($totalStay / 60, 1) ?>h · 移動 <?= round($totalTravel / 60, 1) ?>h</small></article>
        <article class="stat"><span>預估步數</span><strong><?= number_format($totalSteps) ?></strong><small>平均每天 <?= number_format((int)round($totalSteps / max(1, $days))) ?> 步</small></article>
    </section>

    <section class="chart-grid">
        <article class="chart-card">
            <div><p class="eyebrow">Category</p><h2>景點分類比例</h2></div>
            <div id="categoryChart" class="chart-box"></div>
        </article>
        <article class="chart-card">
            <div><p class="eyebrow">Area</p><h2>主要區域分布</h2></div>
            <div id="areaChart" class="chart-box"></div>
        </article>
        <article class="chart-card wide">
            <div><p class="eyebrow">Time</p><h2>每天停留與移動時間</h2></div>
            <div id="timeChart" class="chart-box tall"></div>
        </article>
        <article class="chart-card">
            <div><p class="eyebrow">Budget</p><h2>每天預估花費</h2></div>
            <div id="costChart" class="chart-box"></div>
        </article>
        <article class="chart-card">
            <div><p class="eyebrow">Steps</p><h2>每天預估步數</h2></div>
            <div id="stepChart" class="chart-box"></div>
        </article>
    </section>
</main>

<script>
const categoryRows = <?= json_encode($categoryRows, JSON_UNESCAPED_UNICODE | JSON_NUMERIC_CHECK) ?>;
const areaRows = <?= json_encode($areaRows, JSON_UNESCAPED_UNICODE | JSON_NUMERIC_CHECK) ?>;
const dayRows = <?= json_encode($dayRows, JSON_UNESCAPED_UNICODE | JSON_NUMERIC_CHECK) ?>;
const costRows = <?= json_encode($costRows, JSON_UNESCAPED_UNICODE | JSON_NUMERIC_CHECK) ?>;
const stepRows = <?= json_encode($stepRows, JSON_UNESCAPED_UNICODE | JSON_NUMERIC_CHECK) ?>;

google.charts.load('current', { packages: ['corechart'] });
google.charts.setOnLoadCallback(drawCharts);
window.addEventListener('resize', drawCharts);

function chartOptions(title) {
    return {
        title,
        fontName: 'Microsoft JhengHei',
        chartArea: { left: 56, top: 42, width: '78%', height: '68%' },
        legend: { position: 'bottom', textStyle: { color: '#667085' } },
        colors: ['#0f766e', '#d94645', '#d99b35', '#2563eb', '#7c3aed', '#16a34a', '#db2777', '#475467'],
        backgroundColor: 'transparent',
        titleTextStyle: { color: '#1f2933', fontSize: 16, bold: true },
        hAxis: { textStyle: { color: '#667085' }, gridlines: { color: '#eef2f5' } },
        vAxis: { textStyle: { color: '#667085' }, gridlines: { color: '#eef2f5' }, minValue: 0 },
    };
}

function drawCharts() {
    new google.visualization.PieChart(document.getElementById('categoryChart'))
        .draw(google.visualization.arrayToDataTable(categoryRows), { ...chartOptions(''), pieHole: 0.42 });
    new google.visualization.BarChart(document.getElementById('areaChart'))
        .draw(google.visualization.arrayToDataTable(areaRows), chartOptions(''));
    new google.visualization.ColumnChart(document.getElementById('timeChart'))
        .draw(google.visualization.arrayToDataTable(dayRows), { ...chartOptions(''), isStacked: true });
    new google.visualization.ColumnChart(document.getElementById('costChart'))
        .draw(google.visualization.arrayToDataTable(costRows), chartOptions(''));
    new google.visualization.ColumnChart(document.getElementById('stepChart'))
        .draw(google.visualization.arrayToDataTable(stepRows), chartOptions(''));
}
</script>
</body>
</html>
