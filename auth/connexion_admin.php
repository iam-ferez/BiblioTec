<?php
// Démarre la session pour mémoriser la connexion
session_start();
header('Content-Type: application/json');

// Charge le code admin depuis le fichier ignoré par Git
require __DIR__ . '/../configuration/secret.php';

// Récupère les données envoyées par le JavaScript
$data = json_decode(file_get_contents('php://input'), true);

if (isset($data['code']) && $data['code'] === $CODE_SECRET) {
    $_SESSION['admin_connecte'] = true;
    echo json_encode(['succes' => true, 'message' => 'Connexion administrateur réussie !']);
} else {
    echo json_encode(['succes' => false, 'message' => 'Code administrateur incorrect.']);
}