<?php
header('Content-Type: application/json');
require_once '../configuration/Connexion.php';

$data = json_decode(file_get_contents('php://input'), true);

$nom         = trim($data['nom']         ?? '');
$prenom      = trim($data['prenom']      ?? '');
$email       = trim($data['email']       ?? '');
$mdp         =      $data['mdp']         ?? '';
$tel         = trim($data['tel']         ?? '');
$idLivre     =  (int)($data['idLivre']   ?? 0);
$dateEmprunt =       $data['dateEmprunt'] ?? '';
$dateRetour  =       $data['dateRetour']  ?? '';

if (!$nom || !$email || !$mdp || !$idLivre || !$dateEmprunt || !$dateRetour) {
    echo json_encode(['succes' => false, 'message' => 'Données incomplètes.']);
    exit;
}

try {
    // 1. L'utilisateur existe-t-il déjà ?
   $stmt = $pdo->prepare("SELECT Id_Utilisateur FROM UTILISATEUR WHERE LOWER(Email_Utilisateur) = LOWER(?)");
    $stmt->execute([$email]);
    $user = $stmt->fetch();

    if ($user) {
        $idUtilisateur = $user['Id_Utilisateur'];
    } else {
        $mdpHash = password_hash($mdp, PASSWORD_DEFAULT);
        $stmt = $pdo->prepare("
            INSERT INTO UTILISATEUR 
                (Nom_Utilisateur, Prenom_Utilisateur, Email_Utilisateur,
                 Motdepasse_Utilisateur, Telephone_Utilisateur, DateInscription_Utilisateur)
            VALUES (?, ?, ?, ?, ?, CURDATE())
        ");
        $stmt->execute([$nom, $prenom, $email, $mdpHash, $tel]);
        $idUtilisateur = $pdo->lastInsertId();
    }

    // ── NOUVEAU : un utilisateur ne peut avoir qu'une réservation active ──
    $stmt = $pdo->prepare("
        SELECT COUNT(*) FROM RESERVATION
        WHERE Id_Utilisateur = ? AND Statut_Reservation = 'En attente'
    ");
    $stmt->execute([$idUtilisateur]);

    if ($stmt->fetchColumn() > 0) {
        echo json_encode([
            'succes'  => false,
            'message' => 'Vous avez déjà un livre réservé. Retournez-le avant d\'en réserver un autre.'
        ]);
        exit;
    }

    // 2. Trouver un exemplaire disponible
    $stmt = $pdo->prepare("
        SELECT Id_Exemplaire FROM EXEMPLAIRE
        WHERE Id_Livre = ? AND Etat_Exemplaire = 'disponible'
        LIMIT 1
    ");
    $stmt->execute([$idLivre]);
    $exemplaire = $stmt->fetch();

    if (!$exemplaire) {
        echo json_encode(['succes' => false, 'message' => 'Aucun exemplaire disponible pour ce livre.']);
        exit;
    }

    $idExemplaire = $exemplaire['Id_Exemplaire'];

    // 3. Créer la réservation
    $stmt = $pdo->prepare("
        INSERT INTO RESERVATION
            (Date_Reservation, Limite_Reservation, Statut_Reservation, Id_Utilisateur, Id_Exemplaire)
        VALUES (NOW(), ?, 'En attente', ?, ?)
    ");
    $stmt->execute([$dateRetour, $idUtilisateur, $idExemplaire]);

    // 4. Mettre l'exemplaire en statut 'reserve'
    $stmt = $pdo->prepare("
        UPDATE EXEMPLAIRE SET Etat_Exemplaire = 'reserve'
        WHERE Id_Exemplaire = ?
    ");
    $stmt->execute([$idExemplaire]);

    echo json_encode(['succes' => true, 'message' => 'Réservation enregistrée avec succès.']);

} catch (PDOException $e) {
    echo json_encode(['succes' => false, 'message' => 'Erreur : ' . $e->getMessage()]);
}