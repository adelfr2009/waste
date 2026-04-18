<?php
// get_request_photos.php - Get all photos for a specific request
header("Content-Type: application/json");
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: GET");
header("Access-Control-Allow-Headers: Content-Type");

require_once 'db_connect.php';

$request_id = intval($_GET['request_id'] ?? 0);
if (!$request_id) {
    echo json_encode(["status" => "error", "message" => "request_id is required"]);
    exit();
}

try {
    // Auto-create photos table if not exists
    $conn->exec("CREATE TABLE IF NOT EXISTS `request_photos` (
        `id` INT AUTO_INCREMENT PRIMARY KEY,
        `request_id` INT NOT NULL,
        `photo_url` VARCHAR(500) NOT NULL,
        `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4");

    $stmt = $conn->prepare(
        "SELECT id, photo_url, created_at 
         FROM request_photos 
         WHERE request_id = :rid 
         ORDER BY created_at ASC"
    );
    $stmt->execute([':rid' => $request_id]);
    $photos = $stmt->fetchAll(PDO::FETCH_ASSOC);

    echo json_encode([
        "status" => "success",
        "photos" => $photos,
        "count"  => count($photos)
    ]);

} catch (PDOException $e) {
    echo json_encode(["status" => "error", "message" => $e->getMessage()]);
}
?>
