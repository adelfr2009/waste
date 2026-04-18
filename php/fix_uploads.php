<?php
// Temporary setup script - DELETE after use
$uploadDir = __DIR__ . '/uploads/';

$result = [];
$result['upload_dir'] = $uploadDir;
$result['parent_writable'] = is_writable(__DIR__) ? 'YES' : 'NO';

if (!is_dir($uploadDir)) {
    if (mkdir($uploadDir, 0777, true)) {
        chmod($uploadDir, 0777);
        $result['action'] = 'CREATED';
        $result['writable'] = is_writable($uploadDir) ? 'YES' : 'NO';
    } else {
        $result['action'] = 'FAILED_TO_CREATE';
        $result['error'] = error_get_last();
    }
} else {
    chmod($uploadDir, 0777);
    $result['action'] = 'ALREADY_EXISTS';
    $result['writable'] = is_writable($uploadDir) ? 'YES' : 'NO';
}

// Test write
if (is_writable($uploadDir)) {
    $testFile = $uploadDir . 'test_' . time() . '.txt';
    file_put_contents($testFile, 'test');
    if (file_exists($testFile)) {
        unlink($testFile);
        $result['write_test'] = 'PASSED';
    } else {
        $result['write_test'] = 'FAILED';
    }
}

header('Content-Type: application/json');
echo json_encode($result, JSON_PRETTY_PRINT);
