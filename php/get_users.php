<?php
// get_users.php - Get users by role (for admin panel)
header("Content-Type: application/json");
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: GET");
header("Access-Control-Allow-Headers: Content-Type");

require_once 'db_connect.php';

$role = isset($_GET['role']) ? trim($_GET['role']) : '';

try {
    if (!empty($role)) {
        $stmt = $conn->prepare("SELECT id_user, ` First_name` AS first_name, `Last_name` AS last_name, phone, email, address, role, created_at FROM users WHERE role = :role ORDER BY created_at DESC");
        $stmt->execute([':role' => $role]);
    } else {
        $stmt = $conn->prepare("SELECT id_user, ` First_name` AS first_name, `Last_name` AS last_name, phone, email, address, role, created_at FROM users ORDER BY created_at DESC");
        $stmt->execute();
    }

    $users = $stmt->fetchAll();
    echo json_encode($users);
} catch (PDOException $e) {
    http_response_code(500);
    echo json_encode([
        "status" => "error",
        "message" => "Failed to fetch users: " . $e->getMessage()
    ]);
}
?>
