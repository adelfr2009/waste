<?php
// upload_photos.php - Upload photos for a waste collection request
header("Content-Type: application/json");
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST");
header("Access-Control-Allow-Headers: Content-Type");

require_once 'db_connect.php';

try {
    // Auto-create photos table if not exists
    $conn->exec("CREATE TABLE IF NOT EXISTS `request_photos` (
        `id` INT AUTO_INCREMENT PRIMARY KEY,
        `request_id` INT NOT NULL,
        `photo_url` VARCHAR(500) NOT NULL,
        `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4");

    $request_id = intval($_POST['request_id'] ?? 0);
    if (!$request_id) {
        echo json_encode(["status" => "error", "message" => "request_id is required"]);
        exit();
    }

    // Create uploads directory if it doesn't exist
    $uploadDir = __DIR__ . '/uploads/';
    if (!is_dir($uploadDir)) {
        mkdir($uploadDir, 0755, true);
    }

    $uploaded = [];
    $errors   = [];

    foreach ($_FILES as $file) {
        if ($file['error'] !== UPLOAD_ERR_OK) {
            $errors[] = "Upload error code: " . $file['error'];
            continue;
        }

        $ext     = strtolower(pathinfo($file['name'], PATHINFO_EXTENSION));
        $allowed = ['jpg', 'jpeg', 'png', 'webp', 'gif'];
        if (!in_array($ext, $allowed)) {
            $errors[] = "Invalid file type: $ext";
            continue;
        }

        $filename = 'req_' . $request_id . '_' . uniqid() . '.' . $ext;
        $path     = $uploadDir . $filename;

        if (move_uploaded_file($file['tmp_name'], $path)) {
            $url  = 'http://192.227.248.68/waste/uploads/' . $filename;
            $stmt = $conn->prepare(
                "INSERT INTO request_photos (request_id, photo_url) VALUES (:rid, :url)"
            );
            $stmt->execute([':rid' => $request_id, ':url' => $url]);
            $uploaded[] = $url;
        } else {
            $errors[] = "Failed to save file: " . $file['name'];
        }
    }

    echo json_encode([
        "status"   => count($uploaded) > 0 ? "success" : (count($errors) > 0 ? "error" : "empty"),
        "uploaded" => count($uploaded),
        "urls"     => $uploaded,
        "errors"   => $errors
    ]);

} catch (PDOException $e) {
    echo json_encode(["status" => "error", "message" => $e->getMessage()]);
}
?>
