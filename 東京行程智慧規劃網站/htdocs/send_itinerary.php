<?php
require_once __DIR__ . '/planner.php';

$user = require_login();
if ($user['role'] === 'admin') {
    header('Location: ' . app_url('admin.php'));
    exit;
}

$itineraryId = (int)($_GET['id'] ?? 0);
$itinerary = $itineraryId > 0
    ? get_user_itinerary((int)$user['id'], $itineraryId)
    : ensure_itinerary((int)$user['id']);

if (!$itinerary) {
    $itinerary = ensure_itinerary((int)$user['id']);
}

if (!$itinerary) {
    header('Location: ' . app_url('dashboard.php'));
    exit;
}

$prefs = get_preferences((int)$user['id']);
$mailSystem = locate_mail_system();

if (!$mailSystem) {
    http_response_code(500);
    echo '寄信系統檔案尚未上傳完整。請確認 /htdocs/mail_system/index.php、api.php、send.php 和 PHPMailer 資料夾都存在。';
    exit;
}

$mailSystemDir = $mailSystem['dir'];
$uploadDir = $mailSystemDir . '/tmp_uploads';

if (!is_dir($uploadDir) && !mkdir($uploadDir, 0775, true)) {
    http_response_code(500);
    echo '無法建立寄信附件暫存資料夾。';
    exit;
}

$token = bin2hex(random_bytes(16));
$safeTitle = preg_replace('/[^\p{L}\p{N}_-]+/u', '-', (string)$itinerary['title']);
$safeTitle = trim((string)$safeTitle, '-');
if ($safeTitle === '') {
    $safeTitle = 'tokyo-itinerary';
}

$attachmentName = $safeTitle . '.pdf';
$attachmentPath = $uploadDir . '/' . $token . '_' . $attachmentName;
$manifestPath = $uploadDir . '/itinerary_' . $token . '.json';
$pdf = render_itinerary_pdf($itinerary, $prefs);

if (file_put_contents($attachmentPath, $pdf) === false) {
    http_response_code(500);
    echo '無法產生行程附件。';
    exit;
}

$manifest = [
    'path' => $attachmentPath,
    'name' => $attachmentName,
    'size' => filesize($attachmentPath) ?: strlen($pdf),
    'created_at' => time(),
    'user_id' => (int)$user['id'],
    'itinerary_id' => (int)$itinerary['id'],
];
file_put_contents($manifestPath, json_encode($manifest, JSON_UNESCAPED_UNICODE | JSON_PRETTY_PRINT));

$mailUrl = app_url($mailSystem['url']);
$params = http_build_query([
    'itinerary_token' => $token,
    'subject' => '我的東京行程：' . $itinerary['title'],
    'body' => '您好，附件是我在東京行程智慧規劃網站整理好的旅遊行程，請參考。',
]);

header('Location: ' . $mailUrl . '?' . $params);
exit;

function locate_mail_system(): ?array
{
    $patterns = [
        __DIR__ . '/mail_system/index.php',
        __DIR__ . '/mail_system/*/index.php',
        __DIR__ . '/mail_system/mail_system/index.php',
        __DIR__ . '/*/mail_system/index.php',
        __DIR__ . '/*/mail_system/*/index.php',
        __DIR__ . '/mail_system/*/mail_system/index.php',
    ];

    $root = rtrim(str_replace('\\', '/', realpath(__DIR__) ?: __DIR__), '/');
    $candidates = [];
    foreach ($patterns as $pattern) {
        foreach (glob($pattern) ?: [] as $indexPath) {
            $dir = dirname($indexPath);
            $hasMailerFolder = is_dir($dir . '/PHPMailer');
            $hasFlatMailer = is_file($dir . '/Exception.php')
                && is_file($dir . '/PHPMailer.php')
                && is_file($dir . '/SMTP.php');
            if (is_file($dir . '/api.php') && is_file($dir . '/send.php') && ($hasMailerFolder || $hasFlatMailer)) {
                $realDir = rtrim(str_replace('\\', '/', realpath($dir) ?: $dir), '/');
                if (str_starts_with($realDir, $root)) {
                    $relative = trim(substr($realDir, strlen($root)), '/');
                    $candidates[] = [
                        'dir' => $dir,
                        'url' => ($relative === '' ? '' : $relative . '/') . 'index.php',
                    ];
                }
            }
        }
    }

    return $candidates[0] ?? null;
}

function render_itinerary_pdf(array $itinerary, array $prefs): string
{
    $days = (int)$itinerary['days'];
    $generatedAt = date('Y-m-d H:i');
    $grandCost = 0;
    $grandStay = 0;
    $grandTravel = 0;
    $dayData = [];

    for ($day = 1; $day <= $days; $day++) {
        $items = itinerary_items((int)$itinerary['id'], $day);
        $stats = day_stats($items, $prefs);
        $grandCost += (int)$stats['cost'];
        $grandStay += (int)$stats['minutes'];
        $grandTravel += (int)$stats['travel_minutes'];
        $dayData[$day] = ['items' => $items, 'stats' => $stats];
    }

    $pdf = new SimpleItineraryPdf();
    $pdf->addCover(
        (string)$itinerary['title'],
        '東京行程智慧規劃網站 · 產生時間 ' . $generatedAt,
        [
            ['label' => '總天數', 'value' => $days . ' 天'],
            ['label' => '總停留時間', 'value' => format_minutes_for_attachment($grandStay)],
            ['label' => '總移動時間', 'value' => '約 ' . $grandTravel . ' 分'],
            ['label' => '總花費', 'value' => '¥' . number_format($grandCost)],
        ],
        '實際時間會受交通、排隊與天氣影響，建議保留彈性。'
    );

    foreach ($dayData as $day => $payload) {
        $pdf->addDaySection((int)$day, $payload['stats'], $payload['items'], $prefs);
    }

    return $pdf->render();
}

function format_minutes_for_attachment(int $minutes): string
{
    $hours = intdiv($minutes, 60);
    $mins = $minutes % 60;
    if ($hours <= 0) {
        return $mins . ' 分';
    }
    if ($mins === 0) {
        return $hours . ' 小時';
    }
    return $hours . ' 小時 ' . $mins . ' 分';
}

class SimpleItineraryPdf
{
    private array $pages = [];
    private array $commands = [];
    private float $y = 0;
    private float $left = 42;
    private float $right = 42;
    private float $top = 42;
    private float $bottom = 46;
    private float $width = 595.28;
    private float $height = 841.89;

    public function __construct()
    {
        $this->newPage();
    }

    public function addCover(string $title, string $meta, array $cards, string $note): void
    {
        $contentWidth = $this->contentWidth();
        $this->ensureSpace(245);

        $heroHeight = 104;
        $this->rect($this->left, $this->y, $contentWidth, $heroHeight, '0.06 0.36 0.34');
        $this->text($title, $this->left + 20, $this->y - 34, 22, '1 1 1');
        $this->text($meta, $this->left + 20, $this->y - 62, 10, '0.87 0.96 0.94');
        $this->text('Smart Tokyo Itinerary', $this->left + 20, $this->y - 82, 11, '0.96 0.80 0.35');
        $this->y -= $heroHeight + 16;

        $cardGap = 10;
        $cardWidth = ($contentWidth - $cardGap) / 2;
        $cardHeight = 58;
        foreach (array_values($cards) as $index => $card) {
            $row = intdiv($index, 2);
            $col = $index % 2;
            $x = $this->left + ($cardWidth + $cardGap) * $col;
            $top = $this->y - ($cardHeight + $cardGap) * $row;
            $this->rect($x, $top, $cardWidth, $cardHeight, '1 1 1', '0.86 0.89 0.92');
            $this->rect($x, $top, 5, $cardHeight, '0.85 0.29 0.27');
            $this->text((string)$card['label'], $x + 16, $top - 19, 9, '0.40 0.44 0.52');
            $this->text((string)$card['value'], $x + 16, $top - 42, 16, '0.12 0.16 0.20');
        }
        $this->y -= ($cardHeight * 2) + $cardGap + 16;

        $this->rect($this->left, $this->y, $contentWidth, 42, '0.94 0.98 0.97', '0.78 0.90 0.87');
        $this->text($note, $this->left + 14, $this->y - 25, 10, '0.06 0.36 0.34');
        $this->y -= 58;
    }

    public function addDaySection(int $day, array $stats, array $items, array $prefs): void
    {
        $this->ensureSpace(118);
        $contentWidth = $this->contentWidth();
        $summary = '停留 ' . format_minutes_for_attachment((int)$stats['minutes'])
            . ' · 移動約 ' . (int)$stats['travel_minutes'] . ' 分'
            . ' · 預估花費 ¥' . number_format((int)$stats['cost']);

        $this->rect($this->left, $this->y, $contentWidth, 58, '1 1 1', '0.86 0.89 0.92');
        $this->rect($this->left, $this->y, 7, 58, '0.06 0.46 0.43');
        $this->text('Day ' . $day, $this->left + 18, $this->y - 23, 16, '0.06 0.36 0.34');
        $this->text($summary, $this->left + 18, $this->y - 43, 10, '0.40 0.44 0.52');
        $this->y -= 70;

        if (!$items) {
            $this->rect($this->left, $this->y, $contentWidth, 46, '1 1 1', '0.86 0.89 0.92');
            $this->text('這一天尚未安排景點。', $this->left + 14, $this->y - 27, 11, '0.40 0.44 0.52');
            $this->y -= 58;
            return;
        }

        $this->addTableHeader();
        foreach ($items as $idx => $item) {
            $travel = $idx > 0 ? estimate_travel_minutes($items[$idx - 1], $item, $prefs) : 0;
            $this->addSpotRow($item, $idx, $travel);
        }
        $this->y -= 8;
    }

    public function render(): string
    {
        $this->finishPage();
        $kids = [];
        $objects = [];
        $objects[1] = '<< /Type /Catalog /Pages 2 0 R >>';
        $objects[3] = '<< /Type /Font /Subtype /Type0 /BaseFont /MSung-Light /Encoding /UniCNS-UCS2-H /DescendantFonts [ << /Type /Font /Subtype /CIDFontType0 /BaseFont /MSung-Light /CIDSystemInfo << /Registry (Adobe) /Ordering (CNS1) /Supplement 4 >> /DW 1000 >> ] >>';

        foreach ($this->pages as $index => $stream) {
            $contentId = 4 + ($index * 2);
            $pageId = $contentId + 1;
            $kids[] = $pageId . ' 0 R';
            $objects[$contentId] = "<< /Length " . strlen($stream) . " >>\nstream\n" . $stream . "\nendstream";
            $objects[$pageId] = '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595.28 841.89] /Resources << /Font << /F1 3 0 R >> >> /Contents ' . $contentId . ' 0 R >>';
        }

        $objects[2] = '<< /Type /Pages /Kids [' . implode(' ', $kids) . '] /Count ' . count($kids) . ' >>';
        ksort($objects);

        $pdf = "%PDF-1.4\n%" . chr(226) . chr(227) . chr(207) . chr(211) . "\n";
        $offsets = [0];
        foreach ($objects as $id => $body) {
            $offsets[$id] = strlen($pdf);
            $pdf .= $id . " 0 obj\n" . $body . "\nendobj\n";
        }

        $xrefAt = strlen($pdf);
        $maxId = max(array_keys($objects));
        $pdf .= "xref\n0 " . ($maxId + 1) . "\n";
        $pdf .= "0000000000 65535 f \n";
        for ($id = 1; $id <= $maxId; $id++) {
            $pdf .= sprintf("%010d 00000 n \n", $offsets[$id] ?? 0);
        }
        $pdf .= "trailer\n<< /Size " . ($maxId + 1) . " /Root 1 0 R >>\nstartxref\n" . $xrefAt . "\n%%EOF";
        return $pdf;
    }

    private function addTableHeader(): void
    {
        $this->ensureSpace(32);
        $this->rect($this->left, $this->y, $this->contentWidth(), 30, '0.93 0.95 0.97', '0.86 0.89 0.92');
        $this->text('時間', $this->left + 12, $this->y - 19, 9, '0.40 0.44 0.52');
        $this->text('景點與說明', $this->left + 70, $this->y - 19, 9, '0.40 0.44 0.52');
        $this->text('區域', $this->left + 320, $this->y - 19, 9, '0.40 0.44 0.52');
        $this->text('停留/移動', $this->left + 388, $this->y - 19, 9, '0.40 0.44 0.52');
        $this->text('費用', $this->left + 470, $this->y - 19, 9, '0.40 0.44 0.52');
        $this->y -= 30;
    }

    private function addSpotRow(array $item, int $idx, int $travel): void
    {
        $descLines = $this->wrapToWidth((string)$item['description'], 9, 230, 2);
        $rowHeight = 62 + (count($descLines) * 12);
        if ($this->y - $rowHeight < $this->bottom) {
            $this->newPage();
            $this->addTableHeader();
        }

        $fill = $idx % 2 === 0 ? '1 1 1' : '0.98 0.99 1';
        $time = substr((string)($item['planned_time'] ?: '--:--'), 0, 5);
        $meta = $item['category'] . ' · 評分 ' . $item['rating'];
        $travelText = $idx > 0 ? '移動 ' . $travel . ' 分' : '首站';

        $top = $this->y;
        $this->rect($this->left, $top, $this->contentWidth(), $rowHeight, $fill, '0.88 0.91 0.94');
        $this->rect($this->left, $top, 4, $rowHeight, $idx % 2 === 0 ? '0.85 0.29 0.27' : '0.85 0.61 0.21');
        $this->text($time, $this->left + 12, $top - 24, 12, '0.06 0.36 0.34');
        $this->text((string)$item['name'], $this->left + 70, $top - 22, 12, '0.12 0.16 0.20');
        $this->text($meta, $this->left + 70, $top - 39, 9, '0.40 0.44 0.52');
        $this->text((string)$item['area'], $this->left + 320, $top - 24, 10, '0.12 0.16 0.20');
        $this->text('停留 ' . (int)$item['stay_minutes'] . ' 分', $this->left + 388, $top - 24, 9, '0.12 0.16 0.20');
        $this->text($travelText, $this->left + 388, $top - 40, 9, '0.40 0.44 0.52');
        $this->text('¥' . number_format((int)$item['cost_yen']), $this->left + 470, $top - 24, 10, '0.12 0.16 0.20');

        $descY = $top - 57;
        foreach ($descLines as $line) {
            $this->text($line, $this->left + 70, $descY, 9, '0.40 0.44 0.52');
            $descY -= 12;
        }
        $this->y -= $rowHeight;
    }

    private function wrapToWidth(string $text, int $size, float $maxWidth, int $maxLines = 0): array
    {
        $text = trim(preg_replace('/\s+/u', ' ', $text) ?? $text);
        if ($text === '') {
            return [''];
        }

        $maxUnits = max(10, (int)floor($maxWidth / max(1, $size) * 1.75));
        $chars = preg_split('//u', $text, -1, PREG_SPLIT_NO_EMPTY) ?: str_split($text);
        $lines = [];
        $line = '';
        $units = 0;

        foreach ($chars as $char) {
            $weight = preg_match('/^[\x20-\x7E]$/', $char) ? 1 : 2;
            if ($units + $weight > $maxUnits && $line !== '') {
                $lines[] = $line;
                $line = '';
                $units = 0;
            }
            $line .= $char;
            $units += $weight;
        }

        if ($line !== '') {
            $lines[] = $line;
        }
        if ($maxLines > 0 && count($lines) > $maxLines) {
            $lines = array_slice($lines, 0, $maxLines);
            $last = count($lines) - 1;
            $lines[$last] = rtrim($lines[$last], '。,.， ') . '...';
        }
        return $lines;
    }

    private function ensureSpace(float $points): void
    {
        if ($this->y - $points < $this->bottom) {
            $this->newPage();
        }
    }

    private function newPage(): void
    {
        if ($this->commands) {
            $this->finishPage();
        }
        $this->commands = [];
        $this->y = $this->height - $this->top;
        $this->rect(0, $this->height, $this->width, $this->height, '0.96 0.97 0.98');
    }

    private function finishPage(): void
    {
        if (!$this->commands) {
            return;
        }
        $this->pages[] = implode("\n", $this->commands);
        $this->commands = [];
    }

    private function textHex(string $text): string
    {
        $encoded = function_exists('mb_convert_encoding')
            ? mb_convert_encoding($text, 'UTF-16BE', 'UTF-8')
            : iconv('UTF-8', 'UTF-16BE//IGNORE', $text);
        return strtoupper(bin2hex($encoded ?: ''));
    }

    private function text(string $text, float $x, float $baseline, int $size, string $rgb): void
    {
        $hex = $this->textHex($text);
        $this->commands[] = "BT\n{$rgb} rg\n/F1 {$size} Tf\n1 0 0 1 {$x} {$baseline} Tm\n<{$hex}> Tj\nET";
    }

    private function rect(float $x, float $top, float $w, float $h, string $fillRgb, ?string $strokeRgb = null): void
    {
        $bottom = $top - $h;
        if ($strokeRgb) {
            $this->commands[] = "q\n{$fillRgb} rg\n{$strokeRgb} RG\n0.7 w\n{$x} {$bottom} {$w} {$h} re\nB\nQ";
            return;
        }
        $this->commands[] = "q\n{$fillRgb} rg\n{$x} {$bottom} {$w} {$h} re\nf\nQ";
    }

    private function contentWidth(): float
    {
        return $this->width - $this->left - $this->right;
    }
}
