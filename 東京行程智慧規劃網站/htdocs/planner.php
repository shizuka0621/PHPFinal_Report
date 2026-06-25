<?php
declare(strict_types=1);

require_once __DIR__ . '/auth.php';

function default_preferences(int $userId): array
{
    return [
        'user_id' => $userId,
        'personality' => 'balanced',
        'days' => 3,
        'daily_budget' => 6000,
        'daily_steps' => 12000,
        'travelers' => 2,
        'include_suburbs' => 0,
        'suburb_areas' => '',
        'transport' => 'metro',
        'excluded_categories' => '',
        'interests' => '文化,美食,購物',
    ];
}

function get_preferences(int $userId): array
{
    $stmt = db()->prepare('SELECT * FROM user_preferences WHERE user_id = ?');
    $stmt->execute([$userId]);
    $prefs = $stmt->fetch();
    return $prefs ?: default_preferences($userId);
}

function upsert_preferences(int $userId, array $data): void
{
    $excluded = implode(',', array_filter((array)($data['excluded_categories'] ?? [])));
    $interests = implode(',', array_filter((array)($data['interests'] ?? [])));
    $suburbAreas = implode(',', array_filter((array)($data['suburb_areas'] ?? [])));
    $includeSuburbs = !empty($data['include_suburbs']) || $suburbAreas !== '';

    $stmt = db()->prepare(
        'INSERT INTO user_preferences
        (user_id, personality, days, daily_budget, daily_steps, travelers, include_suburbs, suburb_areas, transport, excluded_categories, interests, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW())
        ON DUPLICATE KEY UPDATE
        personality = VALUES(personality),
        days = VALUES(days),
        daily_budget = VALUES(daily_budget),
        daily_steps = VALUES(daily_steps),
        travelers = VALUES(travelers),
        include_suburbs = VALUES(include_suburbs),
        suburb_areas = VALUES(suburb_areas),
        transport = VALUES(transport),
        excluded_categories = VALUES(excluded_categories),
        interests = VALUES(interests),
        updated_at = NOW()'
    );

    $stmt->execute([
        $userId,
        $data['personality'] ?? 'balanced',
        max(1, min(15, (int)($data['days'] ?? 3))),
        max(1000, (int)($data['daily_budget'] ?? 6000)),
        max(3000, (int)($data['daily_steps'] ?? 12000)),
        max(1, (int)($data['travelers'] ?? 2)),
        $includeSuburbs ? 1 : 0,
        $suburbAreas,
        $data['transport'] ?? 'metro',
        $excluded,
        $interests,
    ]);
}

function suburb_options(): array
{
    return [
        '橫濱' => '橫濱',
        '鎌倉' => '鎌倉',
        '川越' => '川越',
        '箱根' => '箱根',
        '日光' => '日光',
        '千葉' => '千葉',
        '舞濱' => '舞濱',
        '高尾山' => '高尾山',
        '三鷹吉祥寺' => '三鷹吉祥寺',
        '河口湖' => '河口湖',
    ];
}

function selected_suburb_areas(array $prefs): array
{
    return array_values(array_intersect(
        array_filter(array_map('trim', explode(',', (string)($prefs['suburb_areas'] ?? '')))),
        array_keys(suburb_options())
    ));
}

function display_tags(?string $tags): string
{
    $parts = array_filter(
        array_map('trim', explode(',', (string)$tags)),
        fn($tag) => $tag !== '' && $tag !== 'extended-seed-20260608'
    );
    return implode('、', $parts);
}

function display_spot_name(array $spot): string
{
    return preg_replace('/\s+(散步路線|美食小店|文化參訪|購物街區|展望拍照點)$/u', '', (string)$spot['name']) ?: (string)$spot['name'];
}

function display_spot_description(array $spot): string
{
    $description = trim((string)($spot['description'] ?? ''));
    $badQuestionMarks = substr_count($description, '?') >= 5;
    $templateText = (str_contains($description, '同區域' . '景點') && str_contains($description, '一起' . '安排'))
        || (str_contains($description, '可體驗當地' . '歷史') && str_contains($description, '周邊' . '景點'))
        || preg_match('/(散步路線|美食小店|文化參訪|購物街區|展望拍照點)$/u', (string)($spot['name'] ?? ''));

    if ($description === '' || $badQuestionMarks || $templateText) {
        $name = display_spot_name($spot);
        $area = (string)($spot['area'] ?? '東京');
        $pick = static function (array $items) use ($name): string {
            return $items[abs((int)crc32($name)) % count($items)];
        };

        if (preg_match('/神社|宮|寺|院|不動堂|八幡|稻荷|辨財天|弁財天/u', $name)) {
            return $pick([
                $name . '保留了' . $area . '的信仰與街區記憶，適合安排參拜、看境內建築與御守授與所。',
                $name . '是' . $area . '具歷史感的寺社停留點，重點可放在本殿、參道與季節花木。',
                $name . '適合放慢腳步參觀，從鳥居、石燈籠到庭院細節都能看出' . $area . '的地方特色。',
            ]);
        }
        if (preg_match('/美術館|博物館|資料館|記念館|紀念館|MUSEUM|Museum|DESIGN|TeNQ/u', $name)) {
            return $pick([
                $name . '以展覽與館藏為主，適合預留完整室內參觀時間，也能作為' . $area . '雨天行程。',
                $name . '能補足' . $area . '的藝術、設計或地方故事，建議先確認當期展覽再安排停留。',
                $name . '屬於需要慢慢看的文化景點，適合和附近咖啡店或書店排成半日路線。',
            ]);
        }
        if (preg_match('/公園|庭園|綠地|海岸|步道|池|溪谷|山頂|海濱|木棧道|Boardwalk|Promenade/u', $name)) {
            return $pick([
                $name . '以戶外景觀與步行空間為主，適合在' . $area . '行程中安排散步、拍照與短暫休息。',
                $name . '的重點是季節景色與開放視野，天氣好時很適合銜接同區其他景點。',
                $name . '適合調整行程節奏，安排在上午或傍晚能避開最擁擠的時段。',
            ]);
        }
        if (preg_match('/商店街|Mall|Outlet|百貨|Plaza|一番街|橫丁|中華街|MARK IS|LaLaport|Atre|COREDO|KITTE|GINZA|Solamachi|Broadway/u', $name)) {
            return $pick([
                $name . '集合購物、餐飲與街區小店，適合在' . $area . '安排採買、用餐與伴手禮時間。',
                $name . '的特色是店鋪密度高，適合放在午餐前後或雨天備案。',
                $name . '可當作' . $area . '的商圈停留點，逛街、甜點與交通銜接都比較方便。',
            ]);
        }
        if (preg_match('/展望|Sky|塔|纜車|摩天輪|Sea Candle|Marine Tower|大橋|觀光通道/u', $name)) {
            return $pick([
                $name . '適合安排觀景與拍照，傍晚到夜間能看到' . $area . '不同的城市或水岸表情。',
                $name . '的重點是視野與高度感，建議依天氣能見度決定是否排進行程。',
                $name . '適合放在路線尾段，白天看街景、晚上看燈景都很有記憶點。',
            ]);
        }
        if (preg_match('/市場|拉麵|Coffee|CAFE|啤酒|T\\.Y\\.HARBOR|虎杖|羊羹|湯寮|溫泉|黑蛋|千客萬來/u', $name)) {
            return $pick([
                $name . '適合作為' . $area . '的用餐或休息點，建議配合營業時間排在午餐、下午茶或晚餐。',
                $name . '能讓行程有明確的補給時間，適合銜接前後步行較多的景點。',
                $name . '以餐飲或休憩體驗為主，安排在同區路線中間可以降低移動疲勞。',
            ]);
        }
        if (preg_match('/Hotel|Ambassador|酒店|站前廣場|站/u', $name)) {
            return $pick([
                $name . '適合作為' . $area . '的集合、轉乘或行程起訖點，周邊交通與商店通常較集中。',
                $name . '的功能偏交通節點，適合拿來銜接下一段路線或安排短暫休息。',
                $name . '周邊動線清楚，適合當作當天路線的定位點，避免景點之間來回折返。',
            ]);
        }

        return $pick([
            $name . '是' . $area . '可以獨立停留的景點，建議依開放時間安排約 60 到 90 分鐘。',
            $name . '適合放入' . $area . '同區路線中，重點是控制停留時間並避開跨區折返。',
            $name . '可作為' . $area . '行程的一站，建議搭配附近交通節點規劃進出順序。',
        ]);
    }

    return $description;
}

function personality_label(string $personality): string
{
    return match ($personality) {
        'shopping' => '購物美食型',
        'culture' => '文化故事型',
        'nature' => '自然散策型',
        'relaxed' => '輕鬆慢遊型',
        default => '均衡探索型',
    };
}

function personality_summary(string $personality): string
{
    return match ($personality) {
        'shopping' => '偏好熱門商圈、百貨、特色店與順路美食，行程會保留較多逛街時間。',
        'culture' => '偏好寺社、博物館、歷史街區與建築景點，行程會重視故事感與文化密度。',
        'nature' => '偏好公園、河岸、近郊散步與戶外景觀，行程會避免過度跨區移動。',
        'relaxed' => '偏好舒適步調、咖啡甜點與彈性停留，行程會降低步數與趕路感。',
        default => '偏好文化、美食、購物與展望的均衡安排，適合第一次東京自由行。',
    };
}

function is_suburb_area(string $area): bool
{
    return in_array($area, array_keys(suburb_options()), true);
}

function route_zone(array $spot): string
{
    $area = (string)$spot['area'];
    if (is_suburb_area($area)) {
        return $area;
    }

    if (in_array($area, ['台東區', '墨田區'], true)) {
        return '淺草・晴空塔・上野';
    }
    if (in_array($area, ['中央區', '千代田區'], true)) {
        return '東京站・銀座・築地';
    }
    if (in_array($area, ['澀谷區', '新宿區', '中野區'], true)) {
        return '新宿・原宿・澀谷';
    }
    if ($area === '港區') {
        return ((float)$spot['latitude'] < 35.64 || (float)$spot['longitude'] > 139.765)
            ? '台場・豐洲・臨海'
            : '六本木・東京鐵塔';
    }
    if ($area === '江東區') {
        return '台場・豐洲・臨海';
    }
    if (in_array($area, ['文京區', '豐島區', '北區'], true)) {
        return '文京・池袋';
    }
    if (in_array($area, ['世田谷區', '目黑區', '品川區'], true)) {
        return '目黑・世田谷・品川';
    }
    if (in_array($area, ['杉並區', '武藏野市'], true)) {
        return '三鷹吉祥寺';
    }
    if (in_array($area, ['江戶川區', '葛飾區'], true)) {
        return '東京東部';
    }

    return $area;
}

function spot_score(array $spot, array $preferred): float
{
    $score = (float)$spot['rating'] * 10;
    if (in_array($spot['category'], $preferred, true)) {
        $score += 35;
    }
    if ((int)$spot['id'] <= 24) {
        $score += 70;
    }
    if (str_contains((string)$spot['description'], '同區域' . '景點') && str_contains((string)$spot['description'], '一起' . '安排')) {
        $score -= 12;
    }
    return $score;
}

function spot_base_name(array $spot): string
{
    $name = preg_replace('/\s+(散步路線|美食小店|文化參訪|購物街區|展望拍照點)$/u', '', (string)$spot['name']);
    $aliases = [
        '淺草寺' => '淺草雷門',
        '上野公園' => '上野恩賜公園',
        '台場海濱公園' => '台場海濱',
        '鎌倉小町通與鶴岡八幡宮' => '鎌倉小町通',
        '東京晴空塔' => '押上晴空塔',
        '東京都廳展望室' => '東京都廳',
        '秋葉原電器街' => '秋葉原',
        '六本木之丘' => '六本木',
        '東京鐵塔' => '東京鐵塔芝公園',
        '吉祥寺井之頭公園' => '井之頭公園',
        '三鷹之森吉卜力美術館' => '三鷹吉卜力周邊',
    ];
    return $aliases[$name] ?? $name;
}

function estimate_travel_minutes(array $from, array $to, array $prefs = []): int
{
    $distance = distance_km(
        (float)$from['latitude'],
        (float)$from['longitude'],
        (float)$to['latitude'],
        (float)$to['longitude']
    );
    $fromSuburb = is_suburb_area((string)$from['area']);
    $toSuburb = is_suburb_area((string)$to['area']);
    $sameZone = route_zone($from) === route_zone($to);

    if ($fromSuburb || $toSuburb) {
        if ((string)$from['area'] === (string)$to['area']) {
            return max(8, (int)round(10 + $distance * 8));
        }
        return max(55, (int)round(45 + $distance * 10));
    }

    if ($sameZone) {
        return max(8, (int)round(8 + $distance * 7));
    }

    return max(22, (int)round(16 + $distance * 9));
}

function route_travel_minutes(array $route, array $prefs = []): int
{
    $total = 0;
    for ($i = 1; $i < count($route); $i++) {
        $total += estimate_travel_minutes($route[$i - 1], $route[$i], $prefs);
    }
    return $total;
}

function route_total_minutes(array $route, array $prefs = []): int
{
    return array_sum(array_map(fn($item) => (int)$item['stay_minutes'], $route)) + route_travel_minutes($route, $prefs);
}

function build_day_route(array $spots, array $preferred, array $prefs, bool $isSuburb): array
{
    usort($spots, fn($a, $b) => spot_score($b, $preferred) <=> spot_score($a, $preferred));
    $maxMinutes = $isSuburb ? 520 : 480;
    $maxStops = $isSuburb ? 4 : 5;
    $route = [];
    $remaining = array_values($spots);
    $selectedBases = [];

    while ($remaining && count($route) < $maxStops) {
        $bestIndex = null;
        $bestScore = -INF;

        foreach ($remaining as $index => $spot) {
            $baseName = spot_base_name($spot);
            if (isset($selectedBases[$baseName])) {
                continue;
            }

            $candidate = [...$route, $spot];
            if (route_total_minutes($candidate, $prefs) > $maxMinutes) {
                continue;
            }

            $travelPenalty = $route ? estimate_travel_minutes($route[count($route) - 1], $spot, $prefs) * 0.45 : 0;
            $score = spot_score($spot, $preferred) - $travelPenalty;
            if ($score > $bestScore) {
                $bestScore = $score;
                $bestIndex = $index;
            }
        }

        if ($bestIndex === null) {
            break;
        }

        $route[] = $remaining[$bestIndex];
        $selectedBases[spot_base_name($remaining[$bestIndex])] = true;
        array_splice($remaining, $bestIndex, 1);
    }

    if (count($route) >= 2) {
        $route = count($route) <= 8 ? best_route_bruteforce($route) : nearest_route_from($route, 0);
    }

    return $route;
}

function cluster_score(array $spots, array $preferred): float
{
    $top = array_slice($spots, 0, 8);
    return array_sum(array_map(fn($spot) => spot_score($spot, $preferred), $top)) + min(30, count($spots));
}

function candidate_day_routes(array $spots, array $preferred, array $prefs, int $days): array
{
    $groups = [];
    foreach ($spots as $spot) {
        $groups[route_zone($spot)][] = $spot;
    }

    foreach ($groups as &$group) {
        usort($group, fn($a, $b) => spot_score($b, $preferred) <=> spot_score($a, $preferred));
    }
    unset($group);

    $suburbGroups = [];
    $cityGroups = [];
    foreach ($groups as $zone => $group) {
        $isSuburb = is_suburb_area((string)$group[0]['area']);
        $route = build_day_route($group, $preferred, $prefs, $isSuburb);
        if (count($route) < 2) {
            continue;
        }
        $entry = [
            'zone' => $zone,
            'is_suburb' => $isSuburb,
            'spots' => $route,
            'score' => cluster_score($group, $preferred),
        ];
        if ($isSuburb) {
            $suburbGroups[] = $entry;
        } else {
            $cityGroups[] = $entry;
        }
    }

    usort($suburbGroups, fn($a, $b) => $b['score'] <=> $a['score']);
    usort($cityGroups, fn($a, $b) => $b['score'] <=> $a['score']);

    $selectedSuburbs = selected_suburb_areas($prefs);
    $includeSuburbs = !empty($prefs['include_suburbs']) || $selectedSuburbs;
    if (!$includeSuburbs) {
        $maxSuburbDays = 0;
    } elseif ($selectedSuburbs) {
        $maxSuburbDays = min(count($suburbGroups), count($selectedSuburbs), $days);
    } else {
        $maxSuburbDays = min(count($suburbGroups), max(1, (int)floor($days / 3)));
    }
    $routes = [];
    $usedZones = [];
    $usedSpotIds = [];

    $addRoute = function (array $entry) use (&$routes, &$usedZones, &$usedSpotIds): void {
        $routes[] = $entry;
        $usedZones[$entry['zone']] = true;
        foreach ($entry['spots'] as $spot) {
            $usedSpotIds[(int)$spot['id']] = true;
        }
    };

    while ($cityGroups && count($routes) < $days - min($maxSuburbDays, count($suburbGroups))) {
        $entry = array_shift($cityGroups);
        $addRoute($entry);
    }

    for ($i = 0; $i < $maxSuburbDays && count($routes) < $days && $i < count($suburbGroups); $i++) {
        $addRoute($suburbGroups[$i]);
    }

    foreach ($cityGroups as $entry) {
        if (count($routes) >= $days) {
            break;
        }
        if (empty($usedZones[$entry['zone']])) {
            $addRoute($entry);
        }
    }

    $round = 2;
    while (count($routes) < $days && $round <= 6) {
        $extraEntries = [];
        foreach ($groups as $zone => $group) {
            $remaining = array_values(array_filter($group, fn($spot) => empty($usedSpotIds[(int)$spot['id']])));
            if (count($remaining) < 2) {
                continue;
            }
            $isSuburb = is_suburb_area((string)$remaining[0]['area']);
            if ($isSuburb && empty($prefs['include_suburbs'])) {
                continue;
            }
            $route = build_day_route($remaining, $preferred, $prefs, $isSuburb);
            if (count($route) < 2) {
                continue;
            }
            $extraEntries[] = [
                'zone' => $zone . ' 第 ' . $round . ' 天',
                'is_suburb' => $isSuburb,
                'spots' => $route,
                'score' => cluster_score($remaining, $preferred) - ($round * 20),
            ];
        }

        usort($extraEntries, fn($a, $b) => $b['score'] <=> $a['score']);
        foreach ($extraEntries as $entry) {
            if (count($routes) >= $days) {
                break 2;
            }
            $addRoute($entry);
        }
        $round++;
    }

    return array_slice($routes, 0, $days);
}

function personality_categories(string $personality): array
{
    return match ($personality) {
        'shopping' => ['購物', '美食', '娛樂'],
        'culture' => ['文化', '歷史', '藝術'],
        'nature' => ['自然', '近郊', '散步'],
        'relaxed' => ['美食', '散步', '展望'],
        default => ['文化', '美食', '購物', '展望'],
    };
}

function generate_itinerary(int $userId): int
{
    $prefs = get_preferences($userId);
    $days = max(1, min(15, (int)$prefs['days']));
    $preferred = personality_categories((string)$prefs['personality']);
    $excluded = array_filter(array_map('trim', explode(',', (string)$prefs['excluded_categories'])));

    $stmt = db()->prepare("UPDATE itineraries SET status = 'archived' WHERE user_id = ? AND status = 'active'");
    $stmt->execute([$userId]);

    $title = '東京自由行 ' . $days . ' 日智慧行程';
    $stmt = db()->prepare('INSERT INTO itineraries (user_id, title, days, status, created_at, updated_at) VALUES (?, ?, ?, "active", NOW(), NOW())');
    $stmt->execute([$userId, $title, $days]);
    $itineraryId = (int)db()->lastInsertId();

    $sql = "SELECT * FROM spots WHERE status = 'active'";
    $params = [];
    $allSuburbs = array_keys(suburb_options());
    $selectedSuburbs = selected_suburb_areas($prefs);
    $includeSuburbs = !empty($prefs['include_suburbs']) || $selectedSuburbs;

    if (!$includeSuburbs) {
        $placeholders = implode(',', array_fill(0, count($allSuburbs), '?'));
        $sql .= " AND category <> '近郊' AND area NOT IN ($placeholders)";
        $params = array_merge($params, $allSuburbs);
    } else {
        if ($selectedSuburbs) {
            $allPlaceholders = implode(',', array_fill(0, count($allSuburbs), '?'));
            $selectedPlaceholders = implode(',', array_fill(0, count($selectedSuburbs), '?'));
            $sql .= " AND (area NOT IN ($allPlaceholders) OR area IN ($selectedPlaceholders))";
            $params = array_merge($params, $allSuburbs, $selectedSuburbs);
        }
    }
    if ($excluded) {
        $placeholders = implode(',', array_fill(0, count($excluded), '?'));
        $sql .= " AND category NOT IN ($placeholders)";
        $params = array_merge($params, $excluded);
    }
    $spots = db()->prepare($sql);
    $spots->execute($params);
    $allSpots = $spots->fetchAll();

    $dayRoutes = candidate_day_routes($allSpots, $preferred, $prefs, $days);
    $insert = db()->prepare('INSERT INTO itinerary_items (itinerary_id, spot_id, day_number, sort_order, planned_time, note) VALUES (?, ?, ?, ?, ?, ?)');

    for ($day = 1; $day <= $days; $day++) {
        $route = $dayRoutes[$day - 1]['spots'] ?? [];
        $currentMinutes = 9 * 60 + 30;

        foreach ($route as $index => $spot) {
            if ($index > 0) {
                $currentMinutes += estimate_travel_minutes($route[$index - 1], $spot, $prefs);
            }
            $time = sprintf('%02d:%02d', intdiv($currentMinutes, 60), $currentMinutes % 60);
            $note = ($dayRoutes[$day - 1]['zone'] ?? route_zone($spot)) . ' 同區順遊';
            $insert->execute([$itineraryId, $spot['id'], $day, $index + 1, $time, $note]);
            $currentMinutes += (int)$spot['stay_minutes'];
        }
    }

    log_activity($userId, '產生新的東京行程');
    return $itineraryId;
}

function get_active_itinerary(int $userId): ?array
{
    $stmt = db()->prepare('SELECT * FROM itineraries WHERE user_id = ? AND status = "active" ORDER BY id DESC LIMIT 1');
    $stmt->execute([$userId]);
    $itinerary = $stmt->fetch();
    return $itinerary ?: null;
}

function ensure_itinerary(int $userId): array
{
    $itinerary = get_active_itinerary($userId);
    if (!$itinerary) {
        generate_itinerary($userId);
        $itinerary = get_active_itinerary($userId);
    }
    return $itinerary;
}

function user_itineraries(int $userId): array
{
    $stmt = db()->prepare(
        'SELECT i.*, COUNT(ii.id) AS spot_count
        FROM itineraries i
        LEFT JOIN itinerary_items ii ON ii.itinerary_id = i.id
        WHERE i.user_id = ?
        GROUP BY i.id
        ORDER BY i.status = "active" DESC, i.updated_at DESC, i.id DESC'
    );
    $stmt->execute([$userId]);
    return $stmt->fetchAll();
}

function get_user_itinerary(int $userId, int $itineraryId): ?array
{
    $stmt = db()->prepare('SELECT * FROM itineraries WHERE id = ? AND user_id = ?');
    $stmt->execute([$itineraryId, $userId]);
    $itinerary = $stmt->fetch();
    return $itinerary ?: null;
}

function itinerary_items(int $itineraryId, int $day): array
{
    $stmt = db()->prepare(
        'SELECT ii.*, s.name, s.category, s.area, s.description, s.latitude, s.longitude, s.rating, s.cost_yen, s.stay_minutes, s.steps_estimate, s.tags
        FROM itinerary_items ii
        JOIN spots s ON s.id = ii.spot_id
        WHERE ii.itinerary_id = ? AND ii.day_number = ?
        ORDER BY ii.sort_order, ii.id'
    );
    $stmt->execute([$itineraryId, $day]);
    return $stmt->fetchAll();
}

function day_stats(array $items, array $prefs): array
{
    $cost = array_sum(array_map(fn($item) => (int)$item['cost_yen'], $items));
    $steps = array_sum(array_map(fn($item) => (int)$item['steps_estimate'], $items));
    $minutes = array_sum(array_map(fn($item) => (int)$item['stay_minutes'], $items));
    $travelMinutes = route_travel_minutes($items, $prefs);

    return [
        'cost' => $cost,
        'steps' => $steps,
        'minutes' => $minutes,
        'travel_minutes' => $travelMinutes,
        'total_minutes' => $minutes + $travelMinutes,
        'budget_percent' => min(100, (int)round($cost / max(1, (int)$prefs['daily_budget']) * 100)),
        'steps_percent' => min(100, (int)round($steps / max(1, (int)$prefs['daily_steps']) * 100)),
    ];
}

function distance_km(float $lat1, float $lon1, float $lat2, float $lon2): float
{
    $earth = 6371;
    $dLat = deg2rad($lat2 - $lat1);
    $dLon = deg2rad($lon2 - $lon1);
    $a = sin($dLat / 2) ** 2 + cos(deg2rad($lat1)) * cos(deg2rad($lat2)) * sin($dLon / 2) ** 2;
    return $earth * 2 * atan2(sqrt($a), sqrt(1 - $a));
}

function route_distance(array $route): float
{
    $total = 0.0;
    for ($i = 1; $i < count($route); $i++) {
        $total += distance_km(
            (float)$route[$i - 1]['latitude'],
            (float)$route[$i - 1]['longitude'],
            (float)$route[$i]['latitude'],
            (float)$route[$i]['longitude']
        );
    }
    return $total;
}

function nearest_route_from(array $items, int $startIndex): array
{
    $remaining = $items;
    $route = [array_splice($remaining, $startIndex, 1)[0]];

    while ($remaining) {
        $current = $route[count($route) - 1];
        $nearestIndex = 0;
        $nearestDistance = PHP_FLOAT_MAX;

        foreach ($remaining as $index => $candidate) {
            $distance = distance_km(
                (float)$current['latitude'],
                (float)$current['longitude'],
                (float)$candidate['latitude'],
                (float)$candidate['longitude']
            );
            if ($distance < $nearestDistance) {
                $nearestDistance = $distance;
                $nearestIndex = $index;
            }
        }

        $route[] = array_splice($remaining, $nearestIndex, 1)[0];
    }

    return $route;
}

function best_route_bruteforce(array $items): array
{
    $bestRoute = [];
    $bestDistance = PHP_FLOAT_MAX;

    $walk = function (array $route, array $remaining, float $distance) use (&$walk, &$bestRoute, &$bestDistance): void {
        if ($distance >= $bestDistance) {
            return;
        }

        if (!$remaining) {
            $bestRoute = $route;
            $bestDistance = $distance;
            return;
        }

        $current = $route[count($route) - 1] ?? null;
        foreach ($remaining as $index => $item) {
            $nextDistance = $distance;
            if ($current) {
                $nextDistance += distance_km(
                    (float)$current['latitude'],
                    (float)$current['longitude'],
                    (float)$item['latitude'],
                    (float)$item['longitude']
                );
            }

            $nextRemaining = $remaining;
            array_splice($nextRemaining, $index, 1);
            $walk([...$route, $item], $nextRemaining, $nextDistance);
        }
    };

    $walk([], $items, 0.0);
    return $bestRoute ?: $items;
}

function optimize_day_route(int $itineraryId, int $day): void
{
    $items = itinerary_items($itineraryId, $day);
    if (count($items) <= 1) {
        return;
    }

    if (count($items) <= 8) {
        $bestRoute = best_route_bruteforce($items);
    } else {
        $bestRoute = $items;
        $bestDistance = PHP_FLOAT_MAX;
        foreach (array_keys($items) as $startIndex) {
            $route = nearest_route_from($items, (int)$startIndex);
            $distance = route_distance($route);
            if ($distance < $bestDistance) {
                $bestDistance = $distance;
                $bestRoute = $route;
            }
        }
    }

    $stmt = db()->prepare('UPDATE itinerary_items SET sort_order = ?, planned_time = ? WHERE id = ?');
    $currentMinutes = 9 * 60 + 30;
    foreach ($bestRoute as $index => $item) {
        if ($index > 0) {
            $currentMinutes += estimate_travel_minutes($bestRoute[$index - 1], $item);
        }
        $time = sprintf('%02d:%02d', intdiv($currentMinutes, 60), $currentMinutes % 60);
        $stmt->execute([$index + 1, $time, (int)$item['id']]);
        $currentMinutes += (int)$item['stay_minutes'];
    }

    $stmt = db()->prepare('UPDATE itineraries SET updated_at = NOW() WHERE id = ?');
    $stmt->execute([$itineraryId]);
}

function recommendations(int $itineraryId, int $day): array
{
    $items = itinerary_items($itineraryId, $day);
    if (!$items) {
        return [];
    }

    $centerLat = array_sum(array_map(fn($item) => (float)$item['latitude'], $items)) / count($items);
    $centerLng = array_sum(array_map(fn($item) => (float)$item['longitude'], $items)) / count($items);
    $usedIds = array_map(fn($item) => (int)$item['spot_id'], $items);
    $usedBases = array_flip(array_map(fn($item) => spot_base_name($item), $items));
    $dayZone = route_zone($items[0]);
    $dayArea = (string)$items[0]['area'];
    $isSuburbDay = is_suburb_area($dayArea);

    $stmt = db()->query("SELECT * FROM spots WHERE status = 'active'");
    $allSpots = $stmt->fetchAll();
    $passes = $isSuburbDay
        ? [
            ['same_area' => true, 'allow_same_base' => false, 'max_distance' => null],
            ['same_area' => true, 'allow_same_base' => true, 'max_distance' => null],
        ]
        : [
            ['same_zone' => true, 'allow_same_base' => false, 'max_distance' => 8],
            ['same_zone' => true, 'allow_same_base' => true, 'max_distance' => 10],
            ['same_area' => true, 'allow_same_base' => true, 'max_distance' => null],
        ];

    $spotsById = [];
    foreach ($passes as $pass) {
        foreach ($allSpots as $spot) {
            $spotId = (int)$spot['id'];
            if (isset($spotsById[$spotId]) || in_array($spotId, $usedIds, true)) {
                continue;
            }
            if (empty($pass['allow_same_base']) && isset($usedBases[spot_base_name($spot)])) {
                continue;
            }
            if (!empty($pass['same_area']) && (string)$spot['area'] !== $dayArea) {
                continue;
            }
            if (!empty($pass['same_zone']) && (is_suburb_area((string)$spot['area']) || route_zone($spot) !== $dayZone)) {
                continue;
            }

            $distance = distance_km($centerLat, $centerLng, (float)$spot['latitude'], (float)$spot['longitude']);
            if (($pass['max_distance'] ?? null) !== null && $distance > (float)$pass['max_distance']) {
                continue;
            }

            $nearestTravel = PHP_INT_MAX;
            foreach ($items as $item) {
                $nearestTravel = min($nearestTravel, estimate_travel_minutes($item, $spot));
            }
            $spot['distance'] = round($distance, 1);
            $spot['travel_minutes'] = $nearestTravel;
            $spotsById[$spotId] = $spot;
        }
        if (count($spotsById) >= 6) {
            break;
        }
    }

    $spots = array_values($spotsById);
    usort($spots, function ($a, $b): int {
        if ((int)$a['travel_minutes'] === (int)$b['travel_minutes']) {
            return (float)$b['rating'] <=> (float)$a['rating'];
        }
        return (int)$a['travel_minutes'] <=> (int)$b['travel_minutes'];
    });

    $deduped = [];
    $seenNames = [];
    foreach ($spots as $spot) {
        $displayName = display_spot_name($spot);
        if (isset($seenNames[$displayName])) {
            continue;
        }
        $seenNames[$displayName] = true;
        $deduped[] = $spot;
        if (count($deduped) >= 6) {
            break;
        }
    }

    return $deduped;
}
