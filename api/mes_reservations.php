<?php
session_start();
header('Content-Type: application/json; charset=utf-8');
require_once '../configuration/Connexion.php';

// On ne fait plus confiance à ?id= : seul l'utilisateur connecté peut voir ses réservations
if (empty($_SESSION['user_id'])) {
    http_response_code(401);
    echo json_encode(['erreur' => 'Non authentifié.']);
    exit;
}

$idUtilisateur = (int)$_SESSION['user_id'];

try {
    $stmt = $pdo->prepare("
        SELECT
            r.Id_Reservation       AS idReservation,
            l.Id_Livre             AS id,
            l.Titre_Livre          AS titre,
            l.Isbn_Livre           AS isbn,
            CONCAT(a.Prenom_Auteur, ' ', a.Nom_Auteur) AS auteur,
            c.Genre_Categorie      AS genre,
            u.Nom_Utilisateur      AS nom,
            u.Prenom_Utilisateur   AS prenom,
            u.Email_Utilisateur    AS email,
            u.Telephone_Utilisateur AS tel,
            r.Date_Reservation     AS dateEmprunt,
            r.Limite_Reservation   AS dateRetour
        FROM RESERVATION r
        JOIN EXEMPLAIRE  e ON r.Id_Exemplaire  = e.Id_Exemplaire
        JOIN LIVRE       l ON e.Id_Livre       = l.Id_Livre
        JOIN AUTEUR      a ON l.Id_Auteur      = a.Id_Auteur
        JOIN CATEGORIE   c ON l.Id_Categorie   = c.Id_Categorie
        JOIN UTILISATEUR u ON r.Id_Utilisateur = u.Id_Utilisateur
        WHERE r.Id_Utilisateur = ?
          AND r.Statut_Reservation = 'En attente'
        ORDER BY r.Date_Reservation DESC
    ");
    $stmt->execute([$idUtilisateur]);
    $resas = $stmt->fetchAll();

    foreach ($resas as &$r) {
        $r['dateEmprunt'] = date('d/m/Y', strtotime($r['dateEmprunt']));
        $r['dateRetour']  = date('d/m/Y', strtotime($r['dateRetour']));
        $r['couleur']     = '#1B4332';
    }
    unset($r);

    echo json_encode($resas, JSON_UNESCAPED_UNICODE);

} catch (PDOException $e) {
    error_log('api/mes_reservations.php : ' . $e->getMessage());
    http_response_code(500);
    echo json_encode(['erreur' => 'Erreur serveur.']);
}