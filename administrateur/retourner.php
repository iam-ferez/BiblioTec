<?php
// Enregistre le retour d'un livre par l'admin :
// la réservation passe à « Retournée » et l'exemplaire redevient disponible.
session_start();
if (empty($_SESSION['admin_connecte'])) {
    header('Location: ../index.html');
    exit;
}
require_once '../configuration/Connexion.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    header('Location: admin.php');
    exit;
}

// Vérification du jeton anti-CSRF
$csrf = isset($_SESSION['csrf_admin']) ? $_SESSION['csrf_admin'] : '';
if ($csrf === '' || !hash_equals($csrf, isset($_POST['csrf']) ? $_POST['csrf'] : '')) {
    header('Location: admin.php?erreur=csrf');
    exit;
}

$idReservation = (int)(isset($_POST['idReservation']) ? $_POST['idReservation'] : 0);
if ($idReservation <= 0) {
    header('Location: admin.php?erreur=reservation');
    exit;
}

try {
    $pdo->beginTransaction();

    // La réservation doit être encore active ; on verrouille la ligne
    $stmt = $pdo->prepare("
        SELECT Id_Exemplaire FROM RESERVATION
        WHERE Id_Reservation = ? AND Statut_Reservation = 'En attente'
        FOR UPDATE
    ");
    $stmt->execute([$idReservation]);
    $idExemplaire = $stmt->fetchColumn();

    if (!$idExemplaire) {
        $pdo->rollBack();
        header('Location: admin.php?erreur=introuvable');
        exit;
    }

    // Marquer la réservation comme retournée
    $stmt = $pdo->prepare("UPDATE RESERVATION SET Statut_Reservation = 'Retournée' WHERE Id_Reservation = ?");
    $stmt->execute([$idReservation]);

    // Remettre l'exemplaire en disponible
    $stmt = $pdo->prepare("
        UPDATE EXEMPLAIRE SET Etat_Exemplaire = 'disponible'
        WHERE Id_Exemplaire = ? AND Etat_Exemplaire = 'réservé'
    ");
    $stmt->execute([$idExemplaire]);

    $pdo->commit();
    header('Location: admin.php?ok=retour');
    exit;

} catch (PDOException $e) {
    if ($pdo->inTransaction()) {
        $pdo->rollBack();
    }
    error_log('administrateur/retourner.php : ' . $e->getMessage());
    header('Location: admin.php?erreur=serveur');
    exit;
}