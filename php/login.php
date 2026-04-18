<?php
// login.php - Handle user login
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

$email    = trim($input['email'] ?? '');
$password = $input['password'] ?? '';
$role     = trim($input['role'] ?? '');

// Validation
if (empty($email) || empty($password)) {
    echo json_encode(["status" => "error", "message" => "Email and password are required"]);
    exit();
}

// Find user by email and role
$stmt = $conn->prepare("SELECT id_user, ` First_name` AS first_name, `Last_name` AS last_name, phone, email, address, password, role, IFNULL(is_approved, 1) AS is_approved FROM users WHERE email = :email AND role = :role");
$stmt->execute([':email' => $email, ':role' => $role]);

$user = $stmt->fetch();

if (!$user) {
    echo json_encode(["status" => "error", "message" => "User not found or wrong role"]);
    exit();
}

// Verify password
if (!password_verify($password, $user['password'])) {
    echo json_encode(["status" => "error", "message" => "Incorrect password"]);
    exit();
}

// Check if collector is approved
if ($user['role'] === 'collector' && intval($user['is_approved']) === 0) {
    echo json_encode(["status" => "error", "message" => "Your account is pending admin approval. Please wait."]);
    exit();
}

// Remove sensitive fields from response
unset($user['password']);
unset($user['is_approved']);

echo json_encode([
    "status"  => "success",
    "message" => "Login successful",
    "user_id" => $user['id_user'],
    "user"    => $user
]);
?>
