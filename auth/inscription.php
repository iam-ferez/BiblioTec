<?php
header('Content-Type: application/json; charset=utf-8');
require_once '../configuration/Connexion.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    echo json_encode(['succes' => false, 'message' => 'Méthode non autorisée.']);
    exit;
}

$data = json_decode(file_get_contents('php://input'), true);
if (!is_array($data)) {
    $data = [];
}

$nom    = trim($data['nom']    ?? '');
$prenom = trim($data['prenom'] ?? '');
$email  = trim($data['email']  ?? '');
$mdp    =      $data['mdp']    ?? '';
$tel    = trim($data['tel']    ?? '');

if ($nom === '' || $prenom === '' || $email === '' || $mdp === '') {
    echo json_encode(['succes' => false, 'message' => 'Les champs nom, prénom, e-mail et mot de passe sont obligatoires.']);
    exit;
}
if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
    echo json_encode(['succes' => false, 'message' => 'Adresse e-mail invalide.']);
    exit;
}
if (strlen($mdp) < 6) {
    echo json_encode(['succes' => false, 'message' => 'Le mot de passe doit contenir au moins 6 caractères.']);
    exit;
}
if (mb_strlen($nom) > 50 || mb_strlen($prenom) > 50 || strlen($email) > 100 || strlen($tel) > 20) {
    echo json_encode(['succes' => false, 'message' => 'Un des champs est trop long.']);
    exit;
}

try {
    $stmt = $pdo->prepare("SELECT Id_Utilisateur FROM UTILISATEUR WHERE LOWER(Email_Utilisateur) = LOWER(?)");
    $stmt->execute([$email]);
    if ($stmt->fetchColumn()) {
        echo json_encode(['succes' => false, 'message' => 'Cet email est déjà utilisé.']);
        exit;
    }

    $mdpHash = password_hash($mdp, PASSWORD_DEFAULT);
    $stmt = $pdo->prepare("
        INSERT INTO UTILISATEUR
            (Nom_Utilisateur, Prenom_Utilisateur, Email_Utilisateur,
             Motdepasse_Utilisateur, Telephone_Utilisateur, DateInscription_Utilisateur, Role_Utilisateur)
        VALUES (?, ?, ?, ?, ?, CURDATE(), 'utilisateur')
    ");
    $stmt->execute([$nom, $prenom, $email, $mdpHash, ($tel === '' ? null : $tel)]);

    echo json_encode(['succes' => true, 'message' => 'Compte créé avec succès. Vous pouvez vous connecter.']);

} catch (PDOException $e) {
    if ($e->getCode() === '23000') {
        echo json_encode(['succes' => false, 'message' => 'Cet email est déjà utilisé.']);
    } else {
        error_log('auth/inscription.php : ' . $e->getMessage());
        http_response_code(500);
        echo json_encode(['succes' => false, 'message' => 'Erreur serveur, veuillez réessayer.']);
    }
}