<?php
// update_request_status.php - Update request status (accept/reject by collector)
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

$request_id   = $input['request_id'] ?? 0;
$new_status   = trim($input['status'] ?? '');
$collector_id = $input['collector_id'] ?? null;

// Validation
$allowed_statuses = ['accepted', 'rejected', 'completed', 'pending'];
if (empty($request_id) || !in_array($new_status, $allowed_statuses)) {
    echo json_encode(["status" => "error", "message" => "Invalid request ID or status"]);
    exit();
}

try {
    $stmt = $conn->prepare("UPDATE requests SET status = :status, collector_id = :collector_id, updated_at = NOW() 
                             WHERE id = :request_id");
    $stmt->execute([
        ':status'       => $new_status,
        ':collector_id' => $collector_id,
        ':request_id'   => $request_id,
    ]);

    echo json_encode([
        "status"  => "success",
        "message" => "Request status updated to $new_status"
    ]);
} catch (PDOException $e) {
    echo json_encode([
        "status"  => "error",
        "message" => "Failed to update request: " . $e->getMessage()
    ]);
}
?>
