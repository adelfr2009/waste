<?php
// get_pending_users.php - Get collectors waiting for admin approval
header("Content-Type: application/json");
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: GET");
header("Access-Control-Allow-Headers: Content-Type");

require_once 'db_connect.php';

try {
    // Ensure is_approved column exists
    try {
        $conn->exec("ALTER TABLE users ADD COLUMN is_approved TINYINT(1) NOT NULL DEFAULT 1");
    } catch (PDOException $e) {
        // Column already exists, ignore
    }

    $stmt = $conn->prepare("
        SELECT id_user, ` First_name` AS first_name, `Last_name` AS last_name, 
               phone, email, address, role, created_at
        FROM users 
        WHERE role = 'collector' AND is_approved = 0
        ORDER BY created_at DESC
    ");
    $stmt->execute();
    $users = $stmt->fetchAll();

    echo json_encode(["status" => "success", "users" => $users, "count" => count($users)]);
} catch (PDOException $e) {
    http_response_code(500);
    echo json_encode([
        "status" => "error",
        "message" => "Failed to fetch pending users: " . $e->getMessage()
    ]);
}
?>
