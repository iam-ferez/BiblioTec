<?php
session_start();
header('Content-Type: application/json; charset=utf-8');
require_once '../configuration/Connexion.php';

$data = json_decode(file_get_contents('php://input'), true);
if (!is_array($data)) {
    $data = [];
}

$nom         = trim($data['nom']         ?? '');
$prenom      = trim($data['prenom']      ?? '');
$email       = trim($data['email']       ?? '');
$mdp         =      $data['mdp']         ?? '';
$tel         = trim($data['tel']         ?? '');
$idLivre     = (int)($data['idLivre']    ?? 0);
$dateEmprunt =       $data['dateEmprunt'] ?? '';
$dateRetour  =       $data['dateRetour']  ?? '';

// Validation serveur des dates (format Y-m-d et retour > emprunt)
$dEmprunt = DateTime::createFromFormat('Y-m-d', $dateEmprunt);
$dRetour  = DateTime::createFromFormat('Y-m-d', $dateRetour);
$datesOk  = $dEmprunt && $dRetour
         && $dEmprunt->format('Y-m-d') === $dateEmprunt
         && $dRetour->format('Y-m-d') === $dateRetour
         && $dateRetour > $dateEmprunt;

if (!$idLivre || !$datesOk) {
    echo json_encode(['succes' => false, 'message' => 'Données invalides.']);
    exit;
}

try {
    $pdo->beginTransaction();

    // 1. Identifier l'utilisateur
    if (!empty($_SESSION['user_id'])) {
        // Utilisateur connecté : on se fie uniquement à la session
        $stmt = $pdo->prepare("SELECT Id_Utilisateur FROM UTILISATEUR WHERE Id_Utilisateur = ? FOR UPDATE");
        $stmt->execute([(int)$_SESSION['user_id']]);
        $idUtilisateur = $stmt->fetchColumn();

        if (!$idUtilisateur) {
            $pdo->rollBack();
            echo json_encode(['succes' => false, 'message' => 'Session invalide, reconnectez-vous.']);
            exit;
        }
    } else {
        // Utilisateur non connecté : le formulaire doit être complet
        if (!$nom || !$prenom || !$email || !$mdp || !$tel) {
            $pdo->rollBack();
            echo json_encode(['succes' => false, 'message' => 'Données incomplètes.']);
            exit;
        }
        if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
            $pdo->rollBack();
            echo json_encode(['succes' => false, 'message' => 'Adresse e-mail invalide.']);
            exit;
        }

        // Verrou sur la ligne utilisateur pour sérialiser les demandes d'un même compte
        $stmt = $pdo->prepare("SELECT Id_Utilisateur, Motdepasse_Utilisateur FROM UTILISATEUR WHERE LOWER(Email_Utilisateur) = LOWER(?) FOR UPDATE");
        $stmt->execute([$email]);
        $user = $stmt->fetch();

        if ($user) {
            // Le mot de passe est OBLIGATOIRE pour utiliser un compte existant
            if (!password_verify($mdp, $user['Motdepasse_Utilisateur'])) {
                $pdo->rollBack();
                echo json_encode(['succes' => false, 'message' => 'Mot de passe incorrect pour cet e-mail.']);
                exit;
            }
            $idUtilisateur = $user['Id_Utilisateur'];
        } else {
            if (strlen($mdp) < 6) {
                $pdo->rollBack();
                echo json_encode(['succes' => false, 'message' => 'Le mot de passe doit contenir au moins 6 caractères.']);
                exit;
            }
            $stmt = $pdo->prepare("
                INSERT INTO UTILISATEUR
                    (Nom_Utilisateur, Prenom_Utilisateur, Email_Utilisateur,
                     Motdepasse_Utilisateur, Telephone_Utilisateur, DateInscription_Utilisateur, Role_Utilisateur)
                VALUES (?, ?, ?, ?, ?, CURDATE(), 'utilisateur')
            ");
            $stmt->execute([$nom, $prenom, $email, password_hash($mdp, PASSWORD_DEFAULT), $tel]);
            $idUtilisateur = $pdo->lastInsertId();
        }
    }

    // 2. Un seul livre à la fois : une seule réservation active par utilisateur
    $stmt = $pdo->prepare("
        SELECT COUNT(*) FROM RESERVATION
        WHERE Id_Utilisateur = ? AND Statut_Reservation = 'En attente'
    ");
    $stmt->execute([$idUtilisateur]);

    if ($stmt->fetchColumn() > 0) {
        $pdo->rollBack();
        echo json_encode([
            'succes'  => false,
            'message' => 'Vous avez déjà un livre emprunté. Vous devez le rendre avant d\'en emprunter un autre.'
        ]);
        exit;
    }

    // 3. Trouver et verrouiller un exemplaire disponible
    $stmt = $pdo->prepare("
        SELECT Id_Exemplaire FROM EXEMPLAIRE
        WHERE Id_Livre = ? AND Etat_Exemplaire = 'disponible'
        LIMIT 1
        FOR UPDATE
    ");
    $stmt->execute([$idLivre]);
    $idExemplaire = $stmt->fetchColumn();

    if (!$idExemplaire) {
        $pdo->rollBack();
        echo json_encode(['succes' => false, 'message' => 'Aucun exemplaire disponible pour ce livre.']);
        exit;
    }

    // 4. Créer la réservation
    $stmt = $pdo->prepare("
        INSERT INTO RESERVATION
            (Date_Reservation, Limite_Reservation, Statut_Reservation, Id_Utilisateur, Id_Exemplaire)
        VALUES (NOW(), ?, 'En attente', ?, ?)
    ");
    $stmt->execute([$dateRetour . ' 23:59:59', $idUtilisateur, $idExemplaire]);
    $idReservation = (int)$pdo->lastInsertId();

    // 5. Passer l'exemplaire au statut 'réservé' (accentué, comme dans l'enum MySQL)
    $stmt = $pdo->prepare("
        UPDATE EXEMPLAIRE SET Etat_Exemplaire = 'réservé'
        WHERE Id_Exemplaire = ?
    ");
    $stmt->execute([$idExemplaire]);

    $pdo->commit();

    echo json_encode([
        'succes'        => true,
        'idReservation' => $idReservation,
        'message'       => 'Réservation enregistrée avec succès.'
    ]);

} catch (PDOException $e) {
    if ($pdo->inTransaction()) {
        $pdo->rollBack();
    }
    error_log('api/reserver.php : ' . $e->getMessage());
    http_response_code(500);
    echo json_encode(['succes' => false, 'message' => 'Erreur serveur, veuillez réessayer.']);
}