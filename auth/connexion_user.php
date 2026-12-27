<?php
session_start();
header('Content-Type: application/json; charset=utf-8');
require_once '../configuration/Connexion.php';
$db = $pdo;

$data = json_decode(file_get_contents('php://input'), true);
if (!is_array($data)) {
    $data = [];
}

$nom          = trim($data['nom'] ?? '');
$prenom       = trim($data['prenom'] ?? '');
$email        = trim($data['email'] ?? '');
$mot_de_passe = $data['motdepasse'] ?? '';

if ($nom === '' || $prenom === '' || $email === '' || $mot_de_passe === '') {
    echo json_encode(['succes' => false, 'message' => 'Veuillez remplir tous les champs.']);
    exit;
}

try {
    $stmt = $db->prepare("SELECT * FROM UTILISATEUR WHERE Email_Utilisateur = ?");
    $stmt->execute([$email]);
    $user = $stmt->fetch();

    if ($user && password_verify($mot_de_passe, $user['Motdepasse_Utilisateur'])) {

        // Vérification du nom et du prénom (insensible à la casse)
        $nomConforme    = (strcasecmp($user['Nom_Utilisateur'], $nom) === 0);
        $prenomConforme = (strcasecmp($user['Prenom_Utilisateur'], $prenom) === 0);

        if (!$nomConforme || !$prenomConforme) {
            echo json_encode(['succes' => false, 'message' => 'Le nom ou le prénom ne correspond pas à cet e-mail.']);
            exit;
        }

        // Nouvelle session pour éviter la fixation de session
        session_regenerate_id(true);

        $role = strtolower((string)($user['Role_Utilisateur'] ?? 'utilisateur'));

        $_SESSION['user_id'] = (int)$user['Id_Utilisateur'];
        $_SESSION['role']    = $role;
        $_SESSION['nom']     = $user['Nom_Utilisateur'];
        $_SESSION['prenom']  = $user['Prenom_Utilisateur'];

                if ($role === 'admin') {
            // admin.php vérifie cette clé de session : sans elle, il renvoie vers index.html
            $_SESSION['admin_connecte'] = true;

            echo json_encode([
                'succes'   => true,
                'estAdmin' => true,
                'redirect' => 'administrateur/admin.php',
                'message'  => 'Connexion administrateur réussie.'
            ]);
            exit;
        }

        echo json_encode([
            'succes'      => true,
            'estAdmin'    => false,
            'redirect'    => 'index.html',
            'utilisateur' => [
                'id'     => $user['Id_Utilisateur'],
                'nom'    => $user['Nom_Utilisateur'],
                'prenom' => $user['Prenom_Utilisateur'],
                'email'  => $user['Email_Utilisateur'],
                'tel'    => $user['Telephone_Utilisateur']
            ],
            'message'     => 'Connexion réussie.'
        ]);
        
        exit;

    }   // <-- AJOUTE CETTE LIGNE : ferme le if ($user && password_verify(...))

    echo json_encode(['succes' => false, 'message' => 'Email ou mot de passe incorrect.']);

} catch (PDOException $e) {
    error_log('auth/connexion_user.php : ' . $e->getMessage());
    http_response_code(500);
    echo json_encode(['succes' => false, 'message' => 'Erreur serveur, veuillez r��essayer.']);
}