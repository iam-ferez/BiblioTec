<?php
header('Content-Type: application/json');
require_once '../configuration/Connexion.php';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {

    $nom    = trim($_POST['nom']    ?? '');
    $prenom = trim($_POST['prenom'] ?? '');
    $email  = trim($_POST['email']  ?? '');
    $mdp    =      $_POST['mdp']    ?? '';
    $tel    = trim($_POST['tel']    ?? '');

    if (empty($nom) || empty($email) || empty($mdp)) {
        echo json_encode(['succes' => false, 'message' => 'Champs obligatoires manquants.']);
        exit;
    }

    try {
        $mdpHash = password_hash($mdp, PASSWORD_DEFAULT);

        $sql = "INSERT INTO UTILISATEUR 
                    (Nom_Utilisateur, Prenom_Utilisateur, Email_Utilisateur, 
                     Motdepasse_Utilisateur, Telephone_Utilisateur, DateInscription_Utilisateur)
                VALUES (?, ?, ?, ?, ?, CURDATE())";

        $stmt = $pdo->prepare($sql);
        $stmt->execute([$nom, $prenom, $email, $mdpHash, $tel]);

        echo json_encode(['succes' => true, 'message' => 'Inscription réussie !']);

    } catch (PDOException $e) {
        // Code 23000 = email déjà utilisé (violation UNIQUE)
        if ($e->getCode() === '23000') {
            echo json_encode(['succes' => false, 'message' => 'Cet email est déjà utilisé.']);
        } else {
            echo json_encode(['succes' => false, 'message' => 'Erreur : ' . $e->getMessage()]);
        }
    }

} else {
    echo json_encode(['succes' => false, 'message' => 'Méthode non autorisée.']);
}