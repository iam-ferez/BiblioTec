<?php
// session_start();
// header('Content-Type: application/json');
// require_once '../configuration/Connexion.php';

// $data   = json_decode(file_get_contents('php://input'), true);

// $nom    = trim($data['nom']        ?? '');
// $prenom = trim($data['prenom']     ?? '');
// $email  = trim($data['email']      ?? '');
// $mdp    =      $data['motdepasse'] ?? '';

// if (!$nom || !$prenom || !$email || !$mdp) {
//     echo json_encode(['succes' => false, 'message' => 'Tous les champs sont obligatoires.']);
//     exit;
// }

// try {
//     // On cherche l'utilisateur par nom + prénom + email
//     $stmt = $pdo->prepare("
//         SELECT Id_Utilisateur, Nom_Utilisateur, Prenom_Utilisateur, Motdepasse_Utilisateur
//         FROM UTILISATEUR
//         WHERE Email_Utilisateur     = ?
//           AND Nom_Utilisateur       = ?
//           AND Prenom_Utilisateur    = ?
//     ");
//     $stmt->execute([$email, $nom, $prenom]);
//     $user = $stmt->fetch(PDO::FETCH_ASSOC);

//     if (!$user) {
//         echo json_encode(['succes' => false, 'message' => 'Informations incorrectes.']);
//         exit;
//     }

//     // Vérification du mot de passe hashé (le mot de passe n'est jamais visible)
//     if (!password_verify($mdp, $user['Motdepasse_Utilisateur'])) {
//         echo json_encode(['succes' => false, 'message' => 'Mot de passe incorrect.']);
//         exit;
//     }

//     // Connexion réussie — on ne renvoie JAMAIS le mot de passe
//     $_SESSION['utilisateur_id'] = $user['Id_Utilisateur'];

//     echo json_encode([
//         'succes' => true,
//         'utilisateur' => [
//             'id'     => $user['Id_Utilisateur'],
//             'nom'    => $user['Nom_Utilisateur'],
//             'prenom' => $user['Prenom_Utilisateur']
//         ]
//     ]);

// } catch (PDOException $e) {
//     echo json_encode(['succes' => false, 'message' => 'Erreur : ' . $e->getMessage()]);
// }


session_start();
header('Content-Type: application/json');

require_once '../configuration/Connexion.php';

/** @var PDO $db */
if (!isset($db) && isset($pdo)) {
    $db = $pdo;
}

// Récupération des données JSON envoyées par JavaScript
$input = file_get_contents('php://input');
$data = json_decode($input, true);

$nom          = trim($data['nom'] ?? '');
$prenom       = trim($data['prenom'] ?? '');
$email        = trim($data['email'] ?? '');
$mot_de_passe = $data['motdepasse'] ?? '';

// Vérification de la présence des champs
if (empty($nom) || empty($prenom) || empty($email) || empty($mot_de_passe)) {
    echo json_encode(['succes' => false, 'message' => 'Veuillez remplir tous les champs.']);
    exit;
}

try {
    // 1. Recherche de l'utilisateur par Email
    $stmt = $db->prepare("SELECT * FROM utilisateur WHERE Email_Utilisateur = ?");
    $stmt->execute([$email]);
    $user = $stmt->fetch(PDO::FETCH_ASSOC);

    // 2. Vérification de l'existence, du mot de passe, du nom et du prénom
    if ($user && password_verify($mot_de_passe, $user['Motdepasse_Utilisateur'])) {
        
        // Vérification stricte du nom et du prénom (insensible à la casse)
        $nomConforme    = (strcasecmp($user['Nom_Utilisateur'], $nom) === 0);
        $prenomConforme = (strcasecmp($user['Prenom_Utilisateur'], $prenom) === 0);

        if (!$nomConforme || !$prenomConforme) {
            echo json_encode(['succes' => false, 'message' => 'Le nom ou le prénom ne correspond pas à cet e-mail.']);
            exit;
        }

        // Création de la session
        $_SESSION['user_id'] = $user['Id_Utilisateur'];
        $_SESSION['role']    = $user['Role_Utilisateur'];
        $_SESSION['nom']     = $user['Nom_Utilisateur'];
        $_SESSION['prenom']  = $user['Prenom_Utilisateur'];

        // 3. SI RÔLE = ADMIN -> Redirection vers l'espace admin
        if (strtolower($user['Role_Utilisateur']) === 'admin') {
            echo json_encode([
                'succes'   => true,
                'estAdmin' => true,
                'redirect' => 'administrateur/admin.php',
                'message'  => 'Connexion administrateur réussie.'
            ]);
            exit;
        }

        // 4. SI RÔLE = UTILISATEUR -> Connexion sur la page utilisateur
        echo json_encode([
            'succes'      => true,
            'estAdmin'    => false,
            'utilisateur' => [
                'id'     => $user['Id_Utilisateur'],
                'nom'    => $user['Nom_Utilisateur'],
                'prenom' => $user['Prenom_Utilisateur'],
                'email'  => $user['Email_Utilisateur']
            ],
            'message'     => 'Connexion réussie.'
        ]);
        exit;
    }

    echo json_encode(['succes' => false, 'message' => 'Email ou mot de passe incorrect.']);

} catch (PDOException $e) {
    echo json_encode(['succes' => false, 'message' => 'Erreur de base de données : ' . $e->getMessage()]);
}
?>