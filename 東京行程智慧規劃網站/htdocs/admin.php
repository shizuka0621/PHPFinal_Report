<?php
require_once __DIR__ . '/planner.php';
$user = require_admin();
$section = $_GET['section'] ?? 'home';
$message = '';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $adminAction = $_POST['admin_action'] ?? '';
    if ($adminAction === 'save_spot') {
        $id = (int)($_POST['id'] ?? 0);
        $fields = [
            trim($_POST['name'] ?? ''),
            trim($_POST['category'] ?? ''),
            trim($_POST['area'] ?? '東京'),
            trim($_POST['description'] ?? ''),
            (float)($_POST['latitude'] ?? 0),
            (float)($_POST['longitude'] ?? 0),
            (float)($_POST['rating'] ?? 4.5),
            (int)($_POST['cost_yen'] ?? 0),
            (int)($_POST['stay_minutes'] ?? 90),
            (int)($_POST['steps_estimate'] ?? 1500),
            trim($_POST['tags'] ?? ''),
            $_POST['status'] ?? 'active',
        ];
        if ($id > 0) {
            $stmt = db()->prepare('UPDATE spots SET name=?, category=?, area=?, description=?, latitude=?, longitude=?, rating=?, cost_yen=?, stay_minutes=?, steps_estimate=?, tags=?, status=? WHERE id=?');
            $stmt->execute([...$fields, $id]);
            $message = '景點已更新';
        } else {
            $stmt = db()->prepare('INSERT INTO spots (name, category, area, description, latitude, longitude, rating, cost_yen, stay_minutes, steps_estimate, tags, status, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW())');
            $stmt->execute($fields);
            $message = '景點已新增';
        }
        log_activity((int)$user['id'], $message);
        $section = 'spots';
    }
    if ($adminAction === 'delete_spot') {
        $stmt = db()->prepare('UPDATE spots SET status = "inactive" WHERE id = ?');
        $stmt->execute([(int)$_POST['id']]);
        $message = '景點已停用';
        $section = 'spots';
    }
    if ($adminAction === 'delete_user') {
        $targetId = (int)$_POST['id'];
        if ($targetId !== (int)$user['id']) {
            $stmt = db()->prepare('DELETE FROM users WHERE id = ? AND role <> "admin"');
            $stmt->execute([$targetId]);
            $message = '使用者已刪除';
        }
        $section = 'users';
    }
}

$counts = [
    'users' => (int)db()->query('SELECT COUNT(*) FROM users')->fetchColumn(),
    'spots' => (int)db()->query('SELECT COUNT(*) FROM spots WHERE status = "active"')->fetchColumn(),
    'items' => (int)db()->query('SELECT COUNT(*) FROM itinerary_items')->fetchColumn(),
    'itineraries' => (int)db()->query('SELECT COUNT(*) FROM itineraries')->fetchColumn(),
];
$activities = db()->query('SELECT a.*, u.username FROM activities a LEFT JOIN users u ON u.id = a.user_id ORDER BY a.id DESC LIMIT 8')->fetchAll();
$spots = db()->query('SELECT * FROM spots ORDER BY status, category, name')->fetchAll();
$users = db()->query('SELECT u.*, COUNT(i.id) itinerary_count FROM users u LEFT JOIN itineraries i ON i.user_id = u.id GROUP BY u.id ORDER BY u.role, u.id')->fetchAll();
$itineraries = db()->query('SELECT i.*, u.username, COUNT(ii.id) spot_count FROM itineraries i JOIN users u ON u.id = i.user_id LEFT JOIN itinerary_items ii ON ii.itinerary_id = i.id GROUP BY i.id ORDER BY i.id DESC')->fetchAll();

$spotCategoryRows = [['分類', '景點數']];
foreach (db()->query('SELECT category, COUNT(*) AS total FROM spots WHERE status = "active" GROUP BY category ORDER BY total DESC')->fetchAll() as $row) {
    $spotCategoryRows[] = [$row['category'], (int)$row['total']];
}
if (count($spotCategoryRows) === 1) {
    $spotCategoryRows[] = ['尚無景點', 1];
}

$areaRows = [['區域', '景點數']];
foreach (db()->query('SELECT area, COUNT(*) AS total FROM spots WHERE status = "active" GROUP BY area ORDER BY total DESC LIMIT 12')->fetchAll() as $row) {
    $areaRows[] = [$row['area'], (int)$row['total']];
}
if (count($areaRows) === 1) {
    $areaRows[] = ['尚無景點', 1];
}

$itineraryStatusRows = [['狀態', '行程數']];
foreach (db()->query('SELECT status, COUNT(*) AS total FROM itineraries GROUP BY status ORDER BY total DESC')->fetchAll() as $row) {
    $itineraryStatusRows[] = [$row['status'], (int)$row['total']];
}
if (count($itineraryStatusRows) === 1) {
    $itineraryStatusRows[] = ['尚無行程', 1];
}

$userRoleRows = [['角色', '使用者數']];
foreach (db()->query('SELECT role, COUNT(*) AS total FROM users GROUP BY role ORDER BY total DESC')->fetchAll() as $row) {
    $userRoleRows[] = [$row['role'], (int)$row['total']];
}
if (count($userRoleRows) === 1) {
    $userRoleRows[] = ['尚無使用者', 1];
}

$dayUsageRows = [['天數', '行程數']];
foreach (db()->query('SELECT days, COUNT(*) AS total FROM itineraries GROUP BY days ORDER BY days')->fetchAll() as $row) {
    $dayUsageRows[] = [(string)$row['days'] . ' 天', (int)$row['total']];
}
if (count($dayUsageRows) === 1) {
    $dayUsageRows[] = ['尚無行程', 1];
}
?>
<!doctype html>
<html lang="zh-Hant">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>後台管理 - <?= APP_NAME ?></title>
    <link rel="stylesheet" href="assets/css/style.css?v=20260624bg2">
    <?php if ($section === 'analytics'): ?><script src="https://www.gstatic.com/charts/loader.js"></script><?php endif; ?>
</head>
<body>
<header class="site-header">
    <a class="brand" href="index.php">TokyoPlan Admin</a>
    <nav><a href="admin.php">後台</a><a href="logout.php">登出</a></nav>
</header>
<main class="admin-layout">
    <aside class="admin-menu">
        <a class="<?= $section === 'home' ? 'active' : '' ?>" href="admin.php">首頁統計</a>
        <a class="<?= $section === 'spots' ? 'active' : '' ?>" href="admin.php?section=spots">景點管理</a>
        <a class="<?= $section === 'users' ? 'active' : '' ?>" href="admin.php?section=users">使用者管理</a>
        <a class="<?= $section === 'itineraries' ? 'active' : '' ?>" href="admin.php?section=itineraries">行程資料</a>
        <a class="<?= $section === 'analytics' ? 'active' : '' ?>" href="admin.php?section=analytics">分析圖表</a>
    </aside>
    <section class="admin-content">
        <?php if ($message): ?><div class="success"><?= e($message) ?></div><?php endif; ?>

        <?php if ($section === 'home'): ?>
            <div class="page-title"><p class="eyebrow">Overview</p><h1>後台首頁統計</h1></div>
            <div class="stats-grid">
                <article class="stat"><span>使用者總數</span><strong><?= $counts['users'] ?></strong></article>
                <article class="stat"><span>景點總數</span><strong><?= $counts['spots'] ?></strong></article>
                <article class="stat"><span>行程數</span><strong><?= $counts['itineraries'] ?></strong></article>
                <article class="stat"><span>行程項目</span><strong><?= $counts['items'] ?></strong></article>
            </div>
            <section class="panel">
                <h2>最近活動</h2>
                <table><tbody>
                    <?php foreach ($activities as $activity): ?>
                        <tr><td><?= e($activity['username'] ?? '系統') ?></td><td><?= e($activity['message']) ?></td><td><?= e($activity['created_at']) ?></td></tr>
                    <?php endforeach; ?>
                </tbody></table>
            </section>
        <?php endif; ?>

        <?php if ($section === 'spots'): ?>
            <div class="page-title"><p class="eyebrow">Spot manager</p><h1>景點管理</h1></div>
            <form class="panel admin-form" method="post">
                <input type="hidden" name="admin_action" value="save_spot">
                <input name="name" placeholder="景點名稱" required>
                <input name="category" placeholder="分類" required>
                <input name="area" placeholder="地區" value="東京">
                <input name="latitude" placeholder="緯度" required>
                <input name="longitude" placeholder="經度" required>
                <input name="rating" placeholder="評分" value="4.5">
                <input name="cost_yen" placeholder="費用" value="0">
                <input name="stay_minutes" placeholder="停留分鐘" value="90">
                <input name="steps_estimate" placeholder="步數" value="1500">
                <input name="tags" placeholder="提示標籤">
                <textarea name="description" placeholder="描述"></textarea>
                <button class="button primary" type="submit">新增景點</button>
            </form>
            <table class="data-table">
                <thead><tr><th>名稱</th><th>分類</th><th>經緯度</th><th>狀態</th><th>操作</th></tr></thead>
                <tbody>
                <?php foreach ($spots as $spot): ?>
                    <tr>
                        <td><?= e($spot['name']) ?></td>
                        <td><?= e($spot['category']) ?></td>
                        <td><?= e($spot['latitude']) ?>, <?= e($spot['longitude']) ?></td>
                        <td><?= e($spot['status']) ?></td>
                        <td>
                            <details>
                                <summary>編輯</summary>
                                <form class="inline-edit" method="post">
                                    <input type="hidden" name="admin_action" value="save_spot">
                                    <input type="hidden" name="id" value="<?= (int)$spot['id'] ?>">
                                    <input name="name" value="<?= e($spot['name']) ?>">
                                    <input name="category" value="<?= e($spot['category']) ?>">
                                    <input name="area" value="<?= e($spot['area']) ?>">
                                    <textarea name="description"><?= e($spot['description']) ?></textarea>
                                    <input name="latitude" value="<?= e($spot['latitude']) ?>">
                                    <input name="longitude" value="<?= e($spot['longitude']) ?>">
                                    <input name="rating" value="<?= e($spot['rating']) ?>">
                                    <input name="cost_yen" value="<?= e($spot['cost_yen']) ?>">
                                    <input name="stay_minutes" value="<?= e($spot['stay_minutes']) ?>">
                                    <input name="steps_estimate" value="<?= e($spot['steps_estimate']) ?>">
                                    <input name="tags" value="<?= e($spot['tags']) ?>">
                                    <select name="status"><option value="active" <?= $spot['status'] === 'active' ? 'selected' : '' ?>>active</option><option value="inactive" <?= $spot['status'] === 'inactive' ? 'selected' : '' ?>>inactive</option></select>
                                    <button class="button mini" type="submit">儲存</button>
                                </form>
                            </details>
                            <form method="post" class="inline-form">
                                <input type="hidden" name="admin_action" value="delete_spot">
                                <input type="hidden" name="id" value="<?= (int)$spot['id'] ?>">
                                <button class="link-danger" type="submit">刪除</button>
                            </form>
                        </td>
                    </tr>
                <?php endforeach; ?>
                </tbody>
            </table>
        <?php endif; ?>

        <?php if ($section === 'users'): ?>
            <div class="page-title"><p class="eyebrow">Users</p><h1>使用者管理</h1></div>
            <table class="data-table">
                <thead><tr><th>帳號</th><th>Email</th><th>權限</th><th>行程數</th><th>操作</th></tr></thead>
                <tbody>
                <?php foreach ($users as $row): ?>
                    <tr>
                        <td><?= e($row['username']) ?></td>
                        <td><?= e($row['email']) ?></td>
                        <td><?= e($row['role']) ?></td>
                        <td><?= (int)$row['itinerary_count'] ?></td>
                        <td>
                            <?php if ($row['role'] !== 'admin'): ?>
                                <form method="post" class="inline-form"><input type="hidden" name="admin_action" value="delete_user"><input type="hidden" name="id" value="<?= (int)$row['id'] ?>"><button class="link-danger" type="submit">刪除</button></form>
                            <?php else: ?>
                                <span class="muted">管理員保護</span>
                            <?php endif; ?>
                        </td>
                    </tr>
                <?php endforeach; ?>
                </tbody>
            </table>
        <?php endif; ?>

        <?php if ($section === 'itineraries'): ?>
            <div class="page-title"><p class="eyebrow">Itineraries</p><h1>行程資料</h1></div>
            <table class="data-table">
                <thead><tr><th>ID</th><th>使用者</th><th>天數</th><th>景點數</th><th>狀態</th><th>建立時間</th></tr></thead>
                <tbody>
                <?php foreach ($itineraries as $row): ?>
                    <tr><td>#<?= (int)$row['id'] ?></td><td><?= e($row['username']) ?></td><td><?= (int)$row['days'] ?></td><td><?= (int)$row['spot_count'] ?></td><td><?= e($row['status']) ?></td><td><?= e($row['created_at']) ?></td></tr>
                <?php endforeach; ?>
                </tbody>
            </table>
        <?php endif; ?>

        <?php if ($section === 'analytics'): ?>
            <div class="page-title"><p class="eyebrow">Google Charts</p><h1>後台分析圖表</h1></div>
            <div class="stats-grid">
                <article class="stat"><span>使用者總數</span><strong><?= $counts['users'] ?></strong></article>
                <article class="stat"><span>啟用景點</span><strong><?= $counts['spots'] ?></strong></article>
                <article class="stat"><span>行程總數</span><strong><?= $counts['itineraries'] ?></strong></article>
                <article class="stat"><span>行程項目</span><strong><?= $counts['items'] ?></strong></article>
            </div>
            <section class="chart-grid">
                <article class="chart-card">
                    <div><p class="eyebrow">Spots</p><h2>景點分類比例</h2></div>
                    <div id="adminCategoryChart" class="chart-box"></div>
                </article>
                <article class="chart-card">
                    <div><p class="eyebrow">Areas</p><h2>熱門區域排行</h2></div>
                    <div id="adminAreaChart" class="chart-box"></div>
                </article>
                <article class="chart-card">
                    <div><p class="eyebrow">Itineraries</p><h2>行程狀態</h2></div>
                    <div id="adminStatusChart" class="chart-box"></div>
                </article>
                <article class="chart-card">
                    <div><p class="eyebrow">Users</p><h2>使用者角色</h2></div>
                    <div id="adminRoleChart" class="chart-box"></div>
                </article>
                <article class="chart-card wide">
                    <div><p class="eyebrow">Days</p><h2>行程天數分布</h2></div>
                    <div id="adminDaysChart" class="chart-box tall"></div>
                </article>
            </section>
        <?php endif; ?>
    </section>
</main>
<?php if ($section === 'analytics'): ?>
<script>
const adminCategoryRows = <?= json_encode($spotCategoryRows, JSON_UNESCAPED_UNICODE | JSON_NUMERIC_CHECK) ?>;
const adminAreaRows = <?= json_encode($areaRows, JSON_UNESCAPED_UNICODE | JSON_NUMERIC_CHECK) ?>;
const adminStatusRows = <?= json_encode($itineraryStatusRows, JSON_UNESCAPED_UNICODE | JSON_NUMERIC_CHECK) ?>;
const adminRoleRows = <?= json_encode($userRoleRows, JSON_UNESCAPED_UNICODE | JSON_NUMERIC_CHECK) ?>;
const adminDayRows = <?= json_encode($dayUsageRows, JSON_UNESCAPED_UNICODE | JSON_NUMERIC_CHECK) ?>;

google.charts.load('current', { packages: ['corechart'] });
google.charts.setOnLoadCallback(drawAdminCharts);
window.addEventListener('resize', drawAdminCharts);

function adminChartOptions() {
    return {
        fontName: 'Microsoft JhengHei',
        chartArea: { left: 58, top: 28, width: '78%', height: '70%' },
        legend: { position: 'bottom', textStyle: { color: '#667085' } },
        colors: ['#0f766e', '#d94645', '#d99b35', '#2563eb', '#7c3aed', '#16a34a', '#db2777', '#475467'],
        backgroundColor: 'transparent',
        hAxis: { textStyle: { color: '#667085' }, gridlines: { color: '#eef2f5' } },
        vAxis: { textStyle: { color: '#667085' }, gridlines: { color: '#eef2f5' }, minValue: 0 },
    };
}

function drawAdminCharts() {
    new google.visualization.PieChart(document.getElementById('adminCategoryChart'))
        .draw(google.visualization.arrayToDataTable(adminCategoryRows), { ...adminChartOptions(), pieHole: 0.42 });
    new google.visualization.BarChart(document.getElementById('adminAreaChart'))
        .draw(google.visualization.arrayToDataTable(adminAreaRows), adminChartOptions());
    new google.visualization.PieChart(document.getElementById('adminStatusChart'))
        .draw(google.visualization.arrayToDataTable(adminStatusRows), { ...adminChartOptions(), pieHole: 0.5 });
    new google.visualization.PieChart(document.getElementById('adminRoleChart'))
        .draw(google.visualization.arrayToDataTable(adminRoleRows), { ...adminChartOptions(), pieHole: 0.5 });
    new google.visualization.ColumnChart(document.getElementById('adminDaysChart'))
        .draw(google.visualization.arrayToDataTable(adminDayRows), adminChartOptions());
}
</script>
<?php endif; ?>
</body>
</html>
