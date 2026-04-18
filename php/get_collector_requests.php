<?php
// get_collector_requests.php - Get accepted requests for a specific collector
header("Content-Type: application/json");
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: GET");
header("Access-Control-Allow-Headers: Content-Type");

require_once 'db_connect.php';

$collector_id = intval($_GET['collector_id'] ?? 0);

if ($collector_id <= 0) {
    echo json_encode(["status" => "error", "message" => "collector_id is required"]);
    exit();
}

try {
    $stmt = $conn->prepare("
        SELECT r.id, r.user_id, r.collector_id, r.material_type, r.estimated_weight,
               r.description, r.wilaya, r.address, r.status, r.created_at, r.updated_at,
               u.` First_name` AS citizen_first_name, u.`Last_name` AS citizen_last_name, u.phone AS citizen_phone
        FROM requests r
        JOIN users u ON r.user_id = u.id_user
        WHERE r.collector_id = :collector_id
          AND r.status = 'accepted'
        ORDER BY r.created_at DESC
    ");
    $stmt->execute([':collector_id' => $collector_id]);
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
