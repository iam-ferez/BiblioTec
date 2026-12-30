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

// Nombre maximal de tentatives échouées par jour et par compte
define('MAX_TENTATIVES_JOUR', 5);
$MESSAGE_BLOCAGE = 'Trop de tentatives échouées. Veuillez réessayer demain.';

// Renvoie un refus en précisant le champ fautif (pour afficher le message sous le bon champ)
function refuser($champ, $message) {
    echo json_encode([
        'succes'  => false,
        'champ'   => $champ,
        'message' => $message
    ]);
    exit;
}

if ($email === '') {
    refuser('email', "L'adresse e-mail est obligatoire.");
}
if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
    refuser('email', "Format d'e-mail invalide. Exemple : nom@gmail.com");
}
if ($mot_de_passe === '') {
    refuser('mdp', 'Le mot de passe est obligatoire.');
}

try {
    $emailCle = strtolower($email);

    // ── Compteur de tentatives du jour ────────────────────────
    $stmt = $db->prepare("
        SELECT Nb_Echecs, Date_Derniere_Tentative
        FROM TENTATIVE_CONNEXION
        WHERE Email_Utilisateur = ?
    ");
    $stmt->execute([$emailCle]);
    $tentative = $stmt->fetch();

    $echecsAujourdhui = 0;
    if ($tentative && $tentative['Date_Derniere_Tentative'] === date('Y-m-d')) {
        $echecsAujourdhui = (int)$tentative['Nb_Echecs'];
    }

    if ($echecsAujourdhui >= MAX_TENTATIVES_JOUR) {
        refuser('mdp', $MESSAGE_BLOCAGE);
    }

    // Enregistre un échec et renvoie le nombre d'échecs du jour
    $enregistrerEchec = function () use ($db, $emailCle) {
        $stmt = $db->prepare("
            INSERT INTO TENTATIVE_CONNEXION (Email_Utilisateur, Nb_Echecs, Date_Derniere_Tentative)
            VALUES (?, 1, CURDATE())
            ON DUPLICATE KEY UPDATE
                Nb_Echecs = IF(Date_Derniere_Tentative = CURDATE(), Nb_Echecs + 1, 1),
                Date_Derniere_Tentative = CURDATE()
        ");
        $stmt->execute([$emailCle]);

        $stmt = $db->prepare("SELECT Nb_Echecs FROM TENTATIVE_CONNEXION WHERE Email_Utilisateur = ?");
        $stmt->execute([$emailCle]);
        return (int)$stmt->fetchColumn();
    };

    // ── Recherche du compte ───────────────────────────────────
    $stmt = $db->prepare("SELECT * FROM UTILISATEUR WHERE LOWER(Email_Utilisateur) = LOWER(?)");
    $stmt->execute([$email]);
    $user = $stmt->fetch();

    // 1. Aucun compte avec cet e-mail
    if (!$user) {
        refuser('email', 'Compte introuvable. Veuillez créer un compte.');
    }

    // 2. Mot de passe incorrect
    if (!password_verify($mot_de_passe, $user['Motdepasse_Utilisateur'])) {
        $nbEchecs = $enregistrerEchec();
        if ($nbEchecs >= MAX_TENTATIVES_JOUR) {
            refuser('mdp', $MESSAGE_BLOCAGE);
        }
        refuser('mdp', 'Mot de passe incorrect.');
    }

    // 3. Nom et prénom (insensibles à la casse), contrôlés une fois le mot de passe validé
    if ($nom === '' || strcasecmp($user['Nom_Utilisateur'], $nom) !== 0) {
        $nbEchecs = $enregistrerEchec();
        if ($nbEchecs >= MAX_TENTATIVES_JOUR) {
            refuser('nom', $MESSAGE_BLOCAGE);
        }
        refuser('nom', "Le nom ne correspond pas à cet e-mail.");
    }
    if ($prenom === '' || strcasecmp($user['Prenom_Utilisateur'], $prenom) !== 0) {
        $nbEchecs = $enregistrerEchec();
        if ($nbEchecs >= MAX_TENTATIVES_JOUR) {
            refuser('prenom', $MESSAGE_BLOCAGE);
        }
        refuser('prenom', "Le prénom ne correspond pas à cet e-mail.");
    }

    // Connexion réussie : on remet le compteur à zéro
    $stmt = $db->prepare("DELETE FROM TENTATIVE_CONNEXION WHERE Email_Utilisateur = ?");
    $stmt->execute([$emailCle]);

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

} catch (PDOException $e) {
    error_log('auth/connexion_user.php : ' . $e->getMessage());
    http_response_code(500);
    echo json_encode(['succes' => false, 'champ' => 'mdp', 'message' => 'Erreur serveur, veuillez réessayer.']);
}