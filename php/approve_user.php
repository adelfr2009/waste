<?php
// approve_user.php - Admin approves or rejects a collector account
header("Content-Type: application/json");
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST");
header("Access-Control-Allow-Headers: Content-Type");

require_once 'db_connect.php';

$input = json_decode(file_get_contents("php://input"), true);

if (!$input) {
    echo json_encode(["status" => "error", "message" => "Invalid input data"]);
    exit();
}

$user_id = intval($input['user_id'] ?? 0);
$action  = trim($input['action'] ?? ''); // "approve" or "reject"

if ($user_id <= 0 || !in_array($action, ['approve', 'reject'])) {
    echo json_encode(["status" => "error", "message" => "user_id and action (approve/reject) are required"]);
    exit();
}

try {
    if ($action === 'approve') {
        $stmt = $conn->prepare("UPDATE users SET is_approved = 1 WHERE id_user = :id AND role = 'collector'");
        $stmt->execute([':id' => $user_id]);

        if ($stmt->rowCount() > 0) {
            echo json_encode(["status" => "success", "message" => "Collector approved successfully"]);
        } else {
            echo json_encode(["status" => "error", "message" => "User not found or not a collector"]);
        }
    } else {
        // Reject = delete the account
        $stmt = $conn->prepare("DELETE FROM users WHERE id_user = :id AND role = 'collector' AND is_approved = 0");
        $stmt->execute([':id' => $user_id]);

        if ($stmt->rowCount() > 0) {
            echo json_encode(["status" => "success", "message" => "Collector account rejected and removed"]);
        } else {
            echo json_encode(["status" => "error", "message" => "User not found or already approved"]);
        }
    }
} catch (PDOException $e) {
    http_response_code(500);
    echo json_encode([
        "status" => "error",
        "message" => "Database error: " . $e->getMessage()
    ]);
}
?>
