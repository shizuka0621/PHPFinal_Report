<?php
require_once __DIR__ . '/planner.php';
$user = require_login();
if ($user['role'] === 'admin') {
    header('Location: ' . app_url('admin.php'));
    exit;
}
$prefs = get_preferences((int)$user['id']);
$itinerary = ensure_itinerary((int)$user['id']);
$day = max(1, min((int)$itinerary['days'], (int)($_GET['day'] ?? 1)));
$items = itinerary_items((int)$itinerary['id'], $day);
$stats = day_stats($items, $prefs);
$recs = recommendations((int)$itinerary['id'], $day);
$categories = db()->query("SELECT DISTINCT category FROM spots WHERE status = 'active' ORDER BY category")->fetchAll(PDO::FETCH_COLUMN);
$suburbOptions = suburb_options();
$selectedSuburbs = selected_suburb_areas($prefs);
$quizResult = trim((string)($_GET['result'] ?? ''));
$mapPoints = array_map(fn($item) => [
    'name' => display_spot_name($item),
    'category' => $item['category'],
    'area' => $item['area'],
    'lat' => (float)$item['latitude'],
    'lng' => (float)$item['longitude'],
    'order' => (int)$item['sort_order'],
    'time' => $item['planned_time'],
], $items);
?>
<!doctype html>
<html lang="zh-Hant">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Dashboard - <?= APP_NAME ?></title>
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
<main class="dashboard" data-itinerary="<?= (int)$itinerary['id'] ?>" data-day="<?= $day ?>">
    <section class="dash-main">
        <div class="dash-title">
            <div>
                <p class="eyebrow"><?= e(personality_label((string)$prefs['personality'])) ?></p>
                <h1><?= e($itinerary['title']) ?></h1>
            </div>
            <div class="title-actions">
                <a class="button secondary" href="analysis.php?id=<?= (int)$itinerary['id'] ?>">分析</a>
                <a class="button primary" href="<?= e(app_url('send_itinerary.php')) ?>?id=<?= (int)$itinerary['id'] ?>">傳送行程</a>
                <button class="button secondary" data-open-preferences>偏好設定</button>
            </div>
        </div>

        <?php if ($quizResult !== ''): ?>
            <section class="panel result-panel">
                <p class="eyebrow">測驗結果</p>
                <h2><?= e(personality_label((string)$prefs['personality'])) ?></h2>
                <p><?= e(personality_summary((string)$prefs['personality'])) ?></p>
            </section>
        <?php endif; ?>

        <div class="day-tabs">
            <?php for ($i = 1; $i <= (int)$itinerary['days']; $i++): ?>
                <a class="<?= $i === $day ? 'active' : '' ?>" href="dashboard.php?day=<?= $i ?>">Day <?= $i ?></a>
            <?php endfor; ?>
        </div>

        <section class="map-panel real-map-panel">
            <div id="itineraryMap"></div>
            <div class="map-caption">依目前 Day <?= $day ?> 景點順序顯示路線，加入或刪除景點後會自動重新排序。</div>
        </section>

        <section class="stats-grid">
            <article class="stat">
                <span>預算使用率</span>
                <strong><?= $stats['budget_percent'] ?>%</strong>
                <meter min="0" max="100" value="<?= $stats['budget_percent'] ?>"></meter>
                <small>¥<?= number_format($stats['cost']) ?> / ¥<?= number_format((int)$prefs['daily_budget']) ?></small>
            </article>
            <article class="stat">
                <span>步數使用率</span>
                <strong><?= $stats['steps_percent'] ?>%</strong>
                <meter min="0" max="100" value="<?= $stats['steps_percent'] ?>"></meter>
                <small><?= number_format($stats['steps']) ?> / <?= number_format((int)$prefs['daily_steps']) ?> 步</small>
            </article>
            <article class="stat">
                <span>景點數</span>
                <strong><?= count($items) ?></strong>
                <small>今日安排</small>
            </article>
            <article class="stat">
                <span>總行程時間</span>
                <strong><?= round($stats['total_minutes'] / 60, 1) ?>h</strong>
                <small>停留 <?= round($stats['minutes'] / 60, 1) ?>h · 移動 <?= (int)$stats['travel_minutes'] ?> 分</small>
            </article>
        </section>

        <section class="tool-row">
            <input id="spotSearch" placeholder="搜尋景點，例如：銀座">
            <select id="categoryFilter">
                <option value="">全部分類</option>
                <?php foreach ($categories as $category): ?><option value="<?= e($category) ?>"><?= e($category) ?></option><?php endforeach; ?>
            </select>
        </section>
        <div id="searchResults" class="search-results"></div>

        <section class="timeline">
            <?php foreach ($items as $idx => $item): ?>
                <?php $travelFromPrevious = $idx > 0 ? estimate_travel_minutes($items[$idx - 1], $item, $prefs) : 0; ?>
                <article class="spot-card">
                    <div class="time"><?= e($item['planned_time'] ?: sprintf('%02d:00', 9 + $idx * 2)) ?></div>
                    <div>
                        <h2><?= e(display_spot_name($item)) ?></h2>
                        <p><?= e(display_spot_description($item)) ?></p>
                        <div class="tags">
                            <span><?= e($item['category']) ?></span>
                            <span><?= e($item['area']) ?></span>
                            <?php if ($idx > 0): ?><span>移動約 <?= $travelFromPrevious ?> 分</span><?php endif; ?>
                            <span>評分 <?= e((string)$item['rating']) ?></span>
                            <span>¥<?= number_format((int)$item['cost_yen']) ?></span>
                        </div>
                    </div>
                    <button class="icon-button danger" data-remove-item="<?= (int)$item['id'] ?>" title="刪除">×</button>
                </article>
            <?php endforeach; ?>
        </section>
    </section>

    <aside class="recommend-panel">
        <h2>附近推薦景點</h2>
        <?php foreach ($recs as $spot): ?>
            <article class="recommend-card">
                <div>
                    <h3><?= e(display_spot_name($spot)) ?></h3>
                    <p><?= e($spot['area']) ?> · <?= e($spot['category']) ?> · 移動約 <?= (int)$spot['travel_minutes'] ?> 分 · 停留 <?= (int)$spot['stay_minutes'] ?> 分</p>
                    <small><?= e(display_tags($spot['tags'])) ?></small>
                </div>
                <button class="button mini" data-add-spot="<?= (int)$spot['id'] ?>">加入</button>
            </article>
        <?php endforeach; ?>
    </aside>
</main>

<dialog id="preferencesDialog">
    <form class="dialog-form" method="dialog">
        <h2>偏好設定</h2>
        <label>旅遊天數<input name="days" type="number" min="1" max="15" value="<?= (int)$prefs['days'] ?>"></label>
        <label>每日預算（日圓）<input name="daily_budget" type="number" min="1000" step="500" value="<?= (int)$prefs['daily_budget'] ?>"></label>
        <label>每日步數上限<input name="daily_steps" type="number" min="3000" step="500" value="<?= (int)$prefs['daily_steps'] ?>"></label>
        <label>同行人數<input name="travelers" type="number" min="1" value="<?= (int)$prefs['travelers'] ?>"></label>
        <label>交通方式
            <select name="transport">
                <option value="metro" <?= $prefs['transport'] === 'metro' ? 'selected' : '' ?>>地鐵</option>
                <option value="walk" <?= $prefs['transport'] === 'walk' ? 'selected' : '' ?>>步行優先</option>
                <option value="mixed" <?= $prefs['transport'] === 'mixed' ? 'selected' : '' ?>>混合</option>
            </select>
        </label>
        <label class="checkbox"><input type="checkbox" name="include_suburbs" value="1" <?= $prefs['include_suburbs'] ? 'checked' : '' ?>> 加入近郊景點</label>
        <fieldset class="suburb-fieldset">
            <legend>可加入的近郊地區</legend>
            <div class="checkbox-grid">
                <?php foreach ($suburbOptions as $value => $label): ?>
                    <label class="checkbox">
                        <input type="checkbox" name="suburb_areas[]" value="<?= e($value) ?>" <?= in_array($value, $selectedSuburbs, true) ? 'checked' : '' ?>>
                        <?= e($label) ?>
                    </label>
                <?php endforeach; ?>
            </div>
            <p class="muted compact-note">不勾選任何地區時，系統會視為所有近郊都可以加入。</p>
        </fieldset>
        <menu>
            <button class="button ghost" value="cancel">取消</button>
            <button class="button primary" value="save" data-save-preferences>產生行程</button>
        </menu>
    </form>
</dialog>

<script>
window.ITINERARY_POINTS = <?= json_encode($mapPoints, JSON_UNESCAPED_UNICODE | JSON_HEX_TAG | JSON_HEX_APOS | JSON_HEX_AMP | JSON_HEX_QUOT) ?>;
</script>
<script src="assets/js/app.js?v=route-map-20260608"></script>
</body>
</html>
