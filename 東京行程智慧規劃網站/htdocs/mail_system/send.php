<?php
// send.php - Server-Sent Events 串流寄信，即時回報進度
require_once __DIR__ . '/config.php';
session_start();

// ── SSE 標頭 ────────────────────────────────────────
header('Content-Type: text/event-stream; charset=utf-8');
header('Cache-Control: no-cache');
header('X-Accel-Buffering: no');
set_time_limit(0);
ob_implicit_flush(true);
while (ob_get_level() > 0) {
    ob_end_flush();
}

function sse(string $event, array $data): void {
    echo "event: $event\n";
    echo "data: " . json_encode($data, JSON_UNESCAPED_UNICODE) . "\n\n";
    flush();
}

set_exception_handler(function (Throwable $e) {
    sse('error', ['msg' => '後端錯誤：' . $e->getMessage()]);
    exit;
});

// ── PHPMailer ──────────────────────────────────────
loadPHPMailer();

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

// ── 讀取準備好的寄送資料 ────────────────────────────
$token = $_GET['token'] ?? '';
$job = $_SESSION['send_jobs'][$token] ?? null;
unset($_SESSION['send_jobs'][$token]);
session_write_close();

if (!$job) {
    sse('error', ['msg' => '寄送工作已失效，請重新按一次開始寄送']);
    exit;
}

$smtpEmail  = trim($job['smtp_email'] ?? '');
$smtpPass   = trim($job['smtp_pass'] ?? '');
$smtpName   = trim($job['smtp_name'] ?? SMTP_FROM_NAME);
$mode       = $job['mode'] ?? 'all';        // all | random
$count      = (int)($job['count'] ?? 5);    // 隨機時的筆數
$minDelay   = (int)($job['min_delay'] ?? 2);
$maxDelay   = (int)($job['max_delay'] ?? 5);
$subject    = trim($job['subject'] ?? '（無主旨）');
$body       = trim($job['body'] ?? '');
$attachments = $job['attachments'] ?? [];
if (!is_array($attachments)) {
    $attachments = [];
}
if (!empty($attachments)) {
    register_shutdown_function(function () use ($attachments) {
        cleanupAttachments($attachments);
    });
}

if ($minDelay < 0) $minDelay = 0;
if ($maxDelay < 0) $maxDelay = 0;
if ($minDelay > $maxDelay) $maxDelay = $minDelay;

if (!filter_var($smtpEmail, FILTER_VALIDATE_EMAIL) || $smtpPass === '') {
    sse('error', ['msg' => '寄件人 Gmail 或應用程式密碼不正確']);
    exit;
}
if ($subject === '') $subject = '（無主旨）';
if ($body === '') {
    sse('error', ['msg' => '郵件內容不可為空']);
    exit;
}

// ── 取得收件人 ──────────────────────────────────────
$db = getDB();
$allRecipients = $db->query(
    "SELECT no, email, name FROM recipients WHERE status = 'active' ORDER BY no"
)->fetchAll();

if (empty($allRecipients)) {
    sse('error', ['msg' => '收件人清單為空']);
    exit;
}

if ($mode === 'random') {
    $count = max(1, min($count, count($allRecipients)));
    $keys  = array_rand($allRecipients, $count);
    if (!is_array($keys)) $keys = [$keys];
    $recipients = array_map(fn($k) => $allRecipients[$k], $keys);
} else {
    $recipients = $allRecipients;
}

$total   = count($recipients);
$success = 0;
$failed  = 0;

sse('start', ['total' => $total, 'msg' => "準備寄送 $total 封郵件"]);

$logSt = $db->prepare(
    "INSERT INTO send_log (recipient_id, email, subject, status, error_message)
     VALUES (?, ?, ?, ?, ?)"
);

$mail = createMailer($smtpEmail, $smtpPass, $smtpName, $subject, $body, $attachments);

foreach ($recipients as $i => $r) {
    $current = $i + 1;
    $percent = round($current / $total * 100);

    $sendStartedAt = microtime(true);
    $result = sendMail($mail, $r['email']);
    $elapsed = round(microtime(true) - $sendStartedAt, 1);

    if ($result['success']) {
        $success++;
        $status = 'success';
        $errMsg = null;
    } else {
        $failed++;
        $status = 'failed';
        $errMsg = $result['error'] ?? '未知錯誤';
    }

    $logSt->execute([$r['no'], $r['email'], $subject, $status, $errMsg]);

    sse('progress', [
        'current'  => $current,
        'total'    => $total,
        'percent'  => $percent,
        'email'    => $r['email'],
        'status'   => $status,
        'success'  => $success,
        'failed'   => $failed,
        'error'    => $errMsg,
        'elapsed'  => $elapsed,
    ]);

    if ($current < $total) {
        $delay = rand($minDelay, $maxDelay);
        if ($delay > 0) {
            sse('delay', ['seconds' => $delay, 'msg' => "等待 {$delay} 秒後繼續..."]);
            sleep($delay);
        }
    }
}

$mail->smtpClose();

sse('done', [
    'msg'     => "寄送完成！成功 $success 封，失敗 $failed 封",
    'success' => $success,
    'failed'  => $failed,
    'total'   => $total,
]);

// ────────────────────────────────────────────────────
function createMailer(string $smtpEmail, string $smtpPass, string $smtpName, string $subject, string $body, array $attachments): \PHPMailer\PHPMailer\PHPMailer {
    $mail = new \PHPMailer\PHPMailer\PHPMailer(true);

    $mail->isSMTP();
    $mail->Host          = SMTP_HOST;
    $mail->SMTPAuth      = true;
    $mail->Username      = $smtpEmail;
    $mail->Password      = $smtpPass;
    $mail->SMTPSecure    = \PHPMailer\PHPMailer\PHPMailer::ENCRYPTION_SMTPS;
    $mail->Port          = SMTP_PORT;
    $mail->CharSet       = 'UTF-8';
    $mail->Timeout       = 20;
    $mail->SMTPKeepAlive = true;
    $mail->setFrom($smtpEmail, $smtpName ?: SMTP_FROM_NAME);
    foreach ($attachments as $attachment) {
        if (is_array($attachment) && !empty($attachment['path']) && is_file($attachment['path'])) {
            $mail->addAttachment($attachment['path'], $attachment['name'] ?? basename($attachment['path']));
        }
    }
    $mail->isHTML(true);
    $mail->Subject = $subject;
    $mail->Body    = $body;
    $mail->AltBody = strip_tags($body);

    return $mail;
}

function cleanupAttachments(array $attachments): void {
    foreach ($attachments as $attachment) {
        if (is_array($attachment) && !empty($attachment['path']) && is_file($attachment['path'])) {
            unlink($attachment['path']);
        }
        if (is_array($attachment) && !empty($attachment['manifest_path']) && is_file($attachment['manifest_path'])) {
            unlink($attachment['manifest_path']);
        }
    }
}

function sendMail(\PHPMailer\PHPMailer\PHPMailer $mail, string $to): array {
    try {
        $mail->clearAddresses();
        $mail->addAddress($to);
        $mail->send();
        return ['success' => true];
    } catch (Throwable $e) {
        return ['success' => false, 'error' => $mail->ErrorInfo ?: $e->getMessage()];
    }
}
