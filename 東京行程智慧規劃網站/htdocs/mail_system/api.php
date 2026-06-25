<?php
// api.php - 處理所有 AJAX 請求
header('Content-Type: application/json; charset=utf-8');
require_once __DIR__ . '/config.php';
session_start();

$action = $_POST['action'] ?? $_GET['action'] ?? '';

function json_out(array $data): void {
    echo json_encode($data, JSON_UNESCAPED_UNICODE);
    exit;
}

// 避免 PHP warning / fatal 變成 HTML，造成前端 res.json() 失敗卻沒提示
set_exception_handler(function (Throwable $e) {
    http_response_code(500);
    json_out([
        'success' => false,
        'msg' => '後端錯誤：' . $e->getMessage(),
    ]);
});

switch ($action) {

    // ── 準備寄送資料（含寄件人密碼與附件）────────────
    case 'prepare_send':
        $smtpEmail = trim($_POST['smtp_email'] ?? '');
        $smtpPass  = trim($_POST['smtp_pass'] ?? '');
        $smtpName  = trim($_POST['smtp_name'] ?? SMTP_FROM_NAME);
        $subject   = trim($_POST['subject'] ?? '');
        $body      = trim($_POST['body'] ?? '');

        if (!filter_var($smtpEmail, FILTER_VALIDATE_EMAIL)) {
            json_out(['success' => false, 'msg' => '寄件人 Gmail 格式不正確']);
        }
        if ($smtpPass === '') {
            json_out(['success' => false, 'msg' => '請輸入 Google 應用程式密碼']);
        }
        if ($subject === '') {
            json_out(['success' => false, 'msg' => '請輸入主旨']);
        }
        if ($body === '') {
            json_out(['success' => false, 'msg' => '請輸入郵件內容']);
        }

        $attachments = saveAttachments($_FILES['attachments'] ?? null);
        $itineraryAttachment = loadItineraryAttachment($_POST['itinerary_token'] ?? '');
        if ($itineraryAttachment) {
            $attachments[] = $itineraryAttachment;
        }

        $token = bin2hex(random_bytes(16));
        $_SESSION['send_jobs'][$token] = [
            'created_at'  => time(),
            'smtp_email'  => $smtpEmail,
            'smtp_pass'   => $smtpPass,
            'smtp_name'   => $smtpName ?: SMTP_FROM_NAME,
            'mode'        => $_POST['mode'] ?? 'all',
            'count'       => (int)($_POST['count'] ?? 5),
            'min_delay'   => (int)($_POST['min_delay'] ?? 2),
            'max_delay'   => (int)($_POST['max_delay'] ?? 5),
            'subject'     => $subject,
            'body'        => $body,
            'attachments' => $attachments,
        ];

        json_out(['success' => true, 'token' => $token]);

    // ── 取得收件人清單 ──────────────────────────────
    case 'get_recipients':
        $db = getDB();
        $rows = $db->query("SELECT no, email, name, status, created_at FROM recipients ORDER BY no")->fetchAll();
        json_out(['success' => true, 'data' => $rows, 'total' => count($rows)]);

    // ── 新增 Email ──────────────────────────────────
    case 'add_email':
        $email = trim($_POST['email'] ?? '');
        $name  = trim($_POST['name']  ?? '');

        if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
            json_out(['success' => false, 'msg' => '無效的 Email 格式']);
        }

        try {
            $db = getDB();
            $st = $db->prepare("INSERT INTO recipients (email, name) VALUES (?, ?)");
            $st->execute([$email, $name]);
            json_out(['success' => true, 'msg' => "已新增 $email"]);
        } catch (PDOException $e) {
            json_out(['success' => false, 'msg' => 'Email 已存在或資料庫寫入失敗：' . $e->getMessage()]);
        }

    // ── 批次匯入 Email（換行、逗號、分號分隔）──────────
    case 'bulk_import':
        $raw   = trim($_POST['emails'] ?? '');
        $lines = preg_split('/[\r\n,;]+/', $raw);
        $ok = $fail = 0;
        $db = getDB();
        $st = $db->prepare("INSERT IGNORE INTO recipients (email) VALUES (?)");

        foreach ($lines as $line) {
            $email = trim($line);
            if ($email === '') continue;

            if (filter_var($email, FILTER_VALIDATE_EMAIL)) {
                $st->execute([$email]);
                if ($st->rowCount() > 0) {
                    $ok++;
                } else {
                    $fail++; // 重複資料視為跳過
                }
            } else {
                $fail++;
            }
        }
        json_out(['success' => true, 'msg' => "成功匯入 $ok 筆，失敗/跳過 $fail 筆"]);

    // ── 刪除收件人 ──────────────────────────────────
    case 'delete_recipient':
        $id = (int)($_POST['id'] ?? 0);
        $db = getDB();
        $db->prepare("DELETE FROM recipients WHERE no = ?")->execute([$id]);
        json_out(['success' => true, 'msg' => '已刪除']);

    // ── 取得寄送記錄 ────────────────────────────────
    case 'get_logs':
        $db = getDB();
        $rows = $db->query(
            "SELECT id, email, subject, status, sent_at, error_message
             FROM send_log ORDER BY sent_at DESC LIMIT 200"
        )->fetchAll();
        json_out(['success' => true, 'data' => $rows]);

    // ── 單封測試寄信 ────────────────────────────────
    case 'send_single':
        $to      = trim($_POST['to']      ?? '');
        $subject = trim($_POST['subject'] ?? '');
        $body    = trim($_POST['body']    ?? '');
        $smtpEmail = trim($_POST['smtp_email'] ?? '');
        $smtpPass  = trim($_POST['smtp_pass'] ?? '');
        $smtpName  = trim($_POST['smtp_name'] ?? SMTP_FROM_NAME);
        json_out(sendMail($to, $subject, $body, $smtpEmail, $smtpPass, $smtpName));

    default:
        json_out(['success' => false, 'msg' => '未知指令']);
}

function saveAttachments(?array $files): array {
    if (!$files || !isset($files['name']) || !is_array($files['name'])) {
        return [];
    }

    $uploadDir = __DIR__ . '/tmp_uploads';
    if (!is_dir($uploadDir)) {
        mkdir($uploadDir, 0775, true);
    }
    foreach (glob($uploadDir . '/*') ?: [] as $oldFile) {
        if (is_file($oldFile) && filemtime($oldFile) < time() - 3600) {
            unlink($oldFile);
        }
    }

    $attachments = [];
    $totalSize = 0;
    $fileCount = count($files['name']);

    for ($i = 0; $i < $fileCount; $i++) {
        $error = $files['error'][$i] ?? UPLOAD_ERR_NO_FILE;
        if ($error === UPLOAD_ERR_NO_FILE) {
            continue;
        }
        if ($error !== UPLOAD_ERR_OK) {
            cleanupAttachments($attachments);
            json_out(['success' => false, 'msg' => '附件上傳失敗']);
        }

        $size = (int)($files['size'][$i] ?? 0);
        if ($size > 10 * 1024 * 1024) {
            cleanupAttachments($attachments);
            json_out(['success' => false, 'msg' => '單一附件不可超過 10MB']);
        }
        $totalSize += $size;
        if ($totalSize > 25 * 1024 * 1024) {
            cleanupAttachments($attachments);
            json_out(['success' => false, 'msg' => '全部附件合計不可超過 25MB']);
        }

        $safeName = basename((string)$files['name'][$i]);
        $tmpPath = $uploadDir . '/' . bin2hex(random_bytes(16)) . '_' . $safeName;
        if (!move_uploaded_file($files['tmp_name'][$i], $tmpPath)) {
            cleanupAttachments($attachments);
            json_out(['success' => false, 'msg' => '附件儲存失敗']);
        }

        $attachments[] = [
            'path' => $tmpPath,
            'name' => $safeName,
        ];
    }

    return $attachments;
}

function loadItineraryAttachment(string $token): ?array {
    $token = trim($token);
    if ($token === '') {
        return null;
    }
    if (!preg_match('/^[a-f0-9]{32}$/', $token)) {
        json_out(['success' => false, 'msg' => '行程附件代碼不正確']);
    }

    $uploadDir = __DIR__ . '/tmp_uploads';
    $manifestPath = $uploadDir . '/itinerary_' . $token . '.json';
    if (!is_file($manifestPath)) {
        json_out(['success' => false, 'msg' => '找不到自動附加的行程檔案，請從旅遊系統重新點選傳送行程']);
    }

    $data = json_decode((string)file_get_contents($manifestPath), true);
    if (!is_array($data) || empty($data['path'])) {
        json_out(['success' => false, 'msg' => '行程附件資料已損毀，請重新產生']);
    }

    $uploadRoot = realpath($uploadDir);
    $filePath = realpath((string)$data['path']);
    $manifestRealPath = realpath($manifestPath);
    if (!$uploadRoot || !$filePath || strpos($filePath, $uploadRoot . DIRECTORY_SEPARATOR) !== 0 || !is_file($filePath)) {
        json_out(['success' => false, 'msg' => '行程附件檔案不存在，請重新產生']);
    }

    return [
        'path' => $filePath,
        'name' => basename((string)($data['name'] ?? 'tokyo-itinerary.pdf')),
        'manifest_path' => $manifestRealPath ?: $manifestPath,
    ];
}

function cleanupAttachments(array $attachments): void {
    foreach ($attachments as $attachment) {
        if (!empty($attachment['path']) && is_file($attachment['path'])) {
            unlink($attachment['path']);
        }
        if (!empty($attachment['manifest_path']) && is_file($attachment['manifest_path'])) {
            unlink($attachment['manifest_path']);
        }
    }
}

// ────────────────────────────────────────────────────
// 寄信函式：只在真的寄信時才載入 PHPMailer
// 這樣新增 / 匯入收件人不會被 PHPMailer 路徑問題卡住
// ────────────────────────────────────────────────────
function sendMail(string $to, string $subject, string $body, string $smtpEmail, string $smtpPass, string $smtpName): array {
    loadPHPMailer();

    $mail = new \PHPMailer\PHPMailer\PHPMailer(true);

    try {
        $mail->isSMTP();
        $mail->Host       = SMTP_HOST;
        $mail->SMTPAuth   = true;
        $mail->Username   = $smtpEmail;
        $mail->Password   = $smtpPass;
        $mail->SMTPSecure = \PHPMailer\PHPMailer\PHPMailer::ENCRYPTION_SMTPS;
        $mail->Port       = SMTP_PORT;
        $mail->CharSet    = 'UTF-8';
        $mail->setFrom($smtpEmail, $smtpName ?: SMTP_FROM_NAME);
        $mail->addAddress($to);
        $mail->isHTML(true);
        $mail->Subject = $subject;
        $mail->Body    = $body;
        $mail->AltBody = strip_tags($body);
        $mail->send();
        return ['success' => true, 'msg' => '寄送成功'];
    } catch (Throwable $e) {
        return ['success' => false, 'error' => $mail->ErrorInfo ?: $e->getMessage()];
    }
}

function loadPHPMailer(): void
{
    $candidateDirs = [
        __DIR__,
        __DIR__ . '/PHPMailer/src',
        __DIR__ . '/phpmailer',
        __DIR__ . '/../PHPMailer/src',
    ];

    foreach ($candidateDirs as $dir) {
        if (
            is_file($dir . '/Exception.php')
            && is_file($dir . '/PHPMailer.php')
            && is_file($dir . '/SMTP.php')
        ) {
            require_once $dir . '/Exception.php';
            require_once $dir . '/PHPMailer.php';
            require_once $dir . '/SMTP.php';
            return;
        }
    }

    throw new RuntimeException('找不到 PHPMailer。請把 Exception.php、PHPMailer.php、SMTP.php 放在 mail_system 資料夾。');
}
