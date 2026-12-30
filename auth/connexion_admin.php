<?php
session_start();
header('Content-Type: application/json; charset=utf-8');

// Le code admin n'est plus stocké en clair : secret.php contient un hash password_hash()
require __DIR__ . '/../configuration/secret.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    echo json_encode(['succes' => false, 'message' => 'Méthode non autorisée.']);
    exit;
}

$data = json_decode(file_get_contents('php://input'), true);
$code = $data['code'] ?? '';

if (empty($CODE_SECRET_HASH) || !is_string($code) || $code === '') {
    echo json_encode(['succes' => false, 'message' => 'Code administrateur incorrect.']);
    exit;
}

if (password_verify($code, $CODE_SECRET_HASH)) {
    session_regenerate_id(true);
    $_SESSION['admin_connecte'] = true;
    echo json_encode(['succes' => true, 'message' => 'Connexion administrateur réussie !']);
} else {
    echo json_encode(['succes' => false, 'message' => 'Code administrateur incorrect.']);
}