<?php
// get_pending_requests.php - Fetch all pending waste collection requests
header("Content-Type: application/json");
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: GET");
header("Access-Control-Allow-Headers: Content-Type");

require_once 'db_connect.php';

try {
    // Auto-create requests table if it doesn't exist
    $conn->exec("CREATE TABLE IF NOT EXISTS `requests` (
        `id` INT AUTO_INCREMENT PRIMARY KEY,
        `user_id` INT NOT NULL,
        `collector_id` INT DEFAULT NULL,
        `material_type` VARCHAR(100) NOT NULL,
        `estimated_weight` DECIMAL(10,2) NOT NULL,
        `description` TEXT DEFAULT NULL,
        `wilaya` VARCHAR(100) NOT NULL,
        `address` VARCHAR(255) DEFAULT NULL,
        `status` ENUM('pending', 'accepted', 'rejected', 'completed') NOT NULL DEFAULT 'pending',
        `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
        `updated_at` DATETIME DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4");

    $stmt = $conn->prepare("
        SELECT r.id, r.material_type, r.estimated_weight, r.description, r.wilaya, r.address, r.status, r.created_at,
               u.` First_name` AS first_name, u.`Last_name` AS last_name, u.phone
        FROM requests r
        JOIN users u ON r.user_id = u.id_user
        WHERE r.status = 'pending'
        ORDER BY r.created_at DESC
    ");
    $stmt->execute();
    $requests = $stmt->fetchAll();

    echo json_encode($requests);
} catch (PDOException $e) {
    http_response_code(500);
    echo json_encode([
        "status" => "error",
        "message" => "Failed to fetch requests: " . $e->getMessage()
    ]);
}
?>
