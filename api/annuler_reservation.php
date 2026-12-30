<?php
session_start();
header('Content-Type: application/json; charset=utf-8');
require_once '../configuration/Connexion.php';

if (empty($_SESSION['user_id'])) {
    http_response_code(401);
    echo json_encode(['succes' => false, 'message' => 'Non authentifié.']);
    exit;
}

$data = json_decode(file_get_contents('php://input'), true);
$idReservation = (int)($data['idReservation'] ?? 0);

if (!$idReservation) {
    echo json_encode(['succes' => false, 'message' => 'Réservation invalide.']);
    exit;
}

try {
    $pdo->beginTransaction();

    // Vérifie que la réservation appartient bien à l'utilisateur connecté et est encore active
    $stmt = $pdo->prepare("
        SELECT Id_Exemplaire FROM RESERVATION
        WHERE Id_Reservation = ?
          AND Id_Utilisateur = ?
          AND Statut_Reservation = 'En attente'
        FOR UPDATE
    ");
    $stmt->execute([$idReservation, (int)$_SESSION['user_id']]);
    $idExemplaire = $stmt->fetchColumn();

    if (!$idExemplaire) {
        $pdo->rollBack();
        echo json_encode(['succes' => false, 'message' => 'Réservation introuvable.']);
        exit;
    }

    // Annuler la réservation
    $stmt = $pdo->prepare("UPDATE RESERVATION SET Statut_Reservation = 'Annulée' WHERE Id_Reservation = ?");
    $stmt->execute([$idReservation]);

    // Remettre l'exemplaire en disponible
    $stmt = $pdo->prepare("
        UPDATE EXEMPLAIRE SET Etat_Exemplaire = 'disponible'
        WHERE Id_Exemplaire = ? AND Etat_Exemplaire = 'réservé'
    ");
    $stmt->execute([$idExemplaire]);

    $pdo->commit();

    echo json_encode(['succes' => true, 'message' => 'Réservation annulée.']);

} catch (PDOException $e) {
    if ($pdo->inTransaction()) {
        $pdo->rollBack();
    }
    error_log('api/annuler_reservation.php : ' . $e->getMessage());
    http_response_code(500);
    echo json_encode(['succes' => false, 'message' => 'Erreur serveur, veuillez réessayer.']);
}