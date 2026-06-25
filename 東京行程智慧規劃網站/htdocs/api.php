<?php
declare(strict_types=1);

require_once __DIR__ . '/planner.php';

$user = require_login();
$action = $_POST['action'] ?? $_GET['action'] ?? '';

try {
    if ($action === 'remove_item') {
        $itemId = (int)($_POST['item_id'] ?? 0);
        $lookup = db()->prepare(
            'SELECT ii.itinerary_id, ii.day_number
            FROM itinerary_items ii
            JOIN itineraries i ON i.id = ii.itinerary_id
            WHERE ii.id = ? AND i.user_id = ?'
        );
        $lookup->execute([$itemId, (int)$user['id']]);
        $item = $lookup->fetch();
        if (!$item) {
            json_response(['ok' => false, 'message' => '找不到行程項目'], 404);
        }

        $stmt = db()->prepare('DELETE FROM itinerary_items WHERE id = ?');
        $stmt->execute([$itemId]);
        optimize_day_route((int)$item['itinerary_id'], (int)$item['day_number']);
        json_response(['ok' => true]);
    }

    if ($action === 'add_spot') {
        $itineraryId = (int)($_POST['itinerary_id'] ?? 0);
        $spotId = (int)($_POST['spot_id'] ?? 0);
        $day = max(1, (int)($_POST['day'] ?? 1));

        $own = db()->prepare('SELECT * FROM itineraries WHERE id = ? AND user_id = ?');
        $own->execute([$itineraryId, (int)$user['id']]);
        if (!$own->fetch()) {
            json_response(['ok' => false, 'message' => '找不到行程'], 404);
        }

        $exists = db()->prepare('SELECT COUNT(*) FROM itinerary_items WHERE itinerary_id = ? AND day_number = ? AND spot_id = ?');
        $exists->execute([$itineraryId, $day, $spotId]);
        if ((int)$exists->fetchColumn() > 0) {
            json_response(['ok' => true, 'message' => '這個景點已經在今天的行程中']);
        }

        $order = db()->prepare('SELECT COALESCE(MAX(sort_order), 0) + 1 FROM itinerary_items WHERE itinerary_id = ? AND day_number = ?');
        $order->execute([$itineraryId, $day]);
        $sort = (int)$order->fetchColumn();

        $stmt = db()->prepare('INSERT INTO itinerary_items (itinerary_id, spot_id, day_number, sort_order, planned_time, note) VALUES (?, ?, ?, ?, NULL, "使用者自行加入")');
        $stmt->execute([$itineraryId, $spotId, $day, $sort]);
        optimize_day_route($itineraryId, $day);
        log_activity((int)$user['id'], '加入景點到行程');
        json_response(['ok' => true]);
    }

    if ($action === 'search_spots') {
        $q = trim($_GET['q'] ?? '');
        $category = trim($_GET['category'] ?? '');
        $sql = "SELECT id, name, category, area, rating, cost_yen, stay_minutes, tags FROM spots WHERE status = 'active'";
        $params = [];
        if ($q !== '') {
            $sql .= ' AND (name LIKE ? OR description LIKE ? OR tags LIKE ?)';
            $params[] = "%$q%";
            $params[] = "%$q%";
            $params[] = "%$q%";
        }
        if ($category !== '') {
            $sql .= ' AND category = ?';
            $params[] = $category;
        }
        $sql .= ' ORDER BY rating DESC LIMIT 10';
        $stmt = db()->prepare($sql);
        $stmt->execute($params);
        $spots = array_map(function (array $spot): array {
            $spot['name'] = display_spot_name($spot);
            return $spot;
        }, $stmt->fetchAll());
        json_response(['ok' => true, 'spots' => $spots]);
    }

    if ($action === 'save_preferences') {
        $prefs = get_preferences((int)$user['id']);
        upsert_preferences((int)$user['id'], [
            'personality' => $prefs['personality'] ?? 'balanced',
            'days' => $_POST['days'] ?? 3,
            'daily_budget' => $_POST['daily_budget'] ?? 6000,
            'daily_steps' => $_POST['daily_steps'] ?? 12000,
            'travelers' => $_POST['travelers'] ?? 2,
            'include_suburbs' => $_POST['include_suburbs'] ?? 0,
            'suburb_areas' => $_POST['suburb_areas'] ?? [],
            'transport' => $_POST['transport'] ?? 'metro',
            'excluded_categories' => array_filter(explode(',', (string)($prefs['excluded_categories'] ?? ''))),
            'interests' => array_filter(explode(',', (string)($prefs['interests'] ?? ''))),
        ]);
        generate_itinerary((int)$user['id']);
        json_response(['ok' => true]);
    }

    json_response(['ok' => false, 'message' => '未知操作'], 400);
} catch (Throwable $e) {
    json_response(['ok' => false, 'message' => $e->getMessage()], 500);
}
