<?php
// register.php - Handle user registration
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

$first_name = trim($input['first_name'] ?? '');
$last_name  = trim($input['last_name'] ?? '');
$phone      = trim($input['phone'] ?? '');
$email      = trim($input['email'] ?? '');
$address    = trim($input['address'] ?? '');
$password   = $input['password'] ?? '';
$role       = trim($input['role'] ?? 'citizen');

// Validation
if (empty($first_name) || empty($last_name) || empty($email) || empty($password) || empty($role)) {
    echo json_encode(["status" => "error", "message" => "All required fields must be filled"]);
    exit();
}

// Block admin registration
if ($role === 'admin') {
    echo json_encode(["status" => "error", "message" => "Admin registration is not allowed"]);
    exit();
}

// Check if email already exists
$stmt = $conn->prepare("SELECT id_user FROM users WHERE email = :email");
$stmt->execute([':email' => $email]);

if ($stmt->rowCount() > 0) {
    echo json_encode(["status" => "error", "message" => "Email already registered"]);
    exit();
}

// Hash password
$hashedPassword = password_hash($password, PASSWORD_DEFAULT);

// Collectors need admin approval, citizens are auto-approved
$is_approved = ($role === 'collector') ? 0 : 1;

try {
    // Ensure is_approved column exists
    try {
        $conn->exec("ALTER TABLE users ADD COLUMN is_approved TINYINT(1) NOT NULL DEFAULT 1");
    } catch (PDOException $e) {
        // Column already exists, ignore
    }

    $sql = "INSERT INTO users (` First_name`, `Last_name`, phone, email, address, password, role, is_approved)
            VALUES (:first_name, :last_name, :phone, :email, :address, :password, :role, :is_approved)";
    $stmt = $conn->prepare($sql);
    $stmt->execute([
        ':first_name'  => $first_name,
        ':last_name'   => $last_name,
        ':phone'       => $phone,
        ':email'       => $email,
        ':address'     => $address,
        ':password'    => $hashedPassword,
        ':role'        => $role,
        ':is_approved' => $is_approved,
    ]);

    $userId = $conn->lastInsertId();

    $msg = ($role === 'collector')
        ? "Registration successful. Your account is pending admin approval."
        : "Registration successful";

    echo json_encode([
        "status"  => "success",
        "message" => $msg,
        "user_id" => $userId
    ]);
} catch (PDOException $e) {
    echo json_encode([
        "status"  => "error",
        "message" => "Database error: " . $e->getMessage()
    ]);
}
?>
