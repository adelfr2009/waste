<?php
// check_db.php - Diagnostic: show table structure
header("Content-Type: application/json");
header("Access-Control-Allow-Origin: *");

require_once 'db_connect.php';

$result = [];

try {
    // Check users table
    $stmt = $conn->query("DESCRIBE users");
    $result['users_columns'] = $stmt->fetchAll(PDO::FETCH_ASSOC);
} catch (PDOException $e) {
    $result['users_error'] = $e->getMessage();
}

try {
    // Check requests table
    $stmt = $conn->query("DESCRIBE requests");
    $result['requests_columns'] = $stmt->fetchAll(PDO::FETCH_ASSOC);
} catch (PDOException $e) {
    $result['requests_error'] = $e->getMessage();
}

echo json_encode($result, JSON_PRETTY_PRINT);
