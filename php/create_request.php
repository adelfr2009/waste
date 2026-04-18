<?php
// create_request.php - Create a new waste collection request
header("Content-Type: application/json");
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST");
header("Access-Control-Allow-Headers: Content-Type");

require_once 'db_connect.php';

// Read JSON input
$input = json_decode(file_get_contents("php://input"), true);

if (!$input) {
    echo json_encode(["status" => "error", "message" => "Invalid input data"]);
    exit();
}

$user_id          = $input['user_id'] ?? 0;
$material_type    = trim($input['material_type'] ?? '');
$estimated_weight = floatval($input['estimated_weight'] ?? 0);
$description      = trim($input['description'] ?? '');
$wilaya           = trim($input['wilaya'] ?? '');
$address          = trim($input['address'] ?? '');

// Validation
if (empty($user_id) || empty($material_type) || empty($wilaya) || $estimated_weight <= 0) {
    echo json_encode(["status" => "error", "message" => "All required fields must be filled"]);
    exit();
}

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

    $stmt = $conn->prepare("INSERT INTO requests (user_id, material_type, estimated_weight, description, wilaya, address, status, created_at) 
                             VALUES (:user_id, :material_type, :estimated_weight, :description, :wilaya, :address, 'pending', NOW())");

    $stmt->execute([
        ':user_id'          => $user_id,
        ':material_type'    => $material_type,
        ':estimated_weight' => $estimated_weight,
        ':description'      => $description,
        ':wilaya'           => $wilaya,
        ':address'          => $address,
    ]);

    $requestId = $conn->lastInsertId();

    echo json_encode([
        "status"     => "success",
        "message"    => "Request created successfully",
        "request_id" => $requestId
    ]);
} catch (PDOException $e) {
    echo json_encode([
        "status"  => "error",
        "message" => "Failed to create request: " . $e->getMessage()
    ]);
}
?>
