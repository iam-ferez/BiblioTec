<?php

header('Content-Type: application/json; charset=utf-8');
require_once '../configuration/Connexion.php';

$couleurs = [
    'Roman'           => '#1B4332',
    'Science-fiction' => '#1A1A2F',
    'Histoire'        => '#2D1B0E',
    'Philosophie'     => '#0A2A0A',
    'Informatique'    => '#0A1A2A',
    'Biographie'      => '#2A1A06',
    'Poésie'          => '#2A0A2A',
    'Essai'           => '#1A2A0A',
    'Conte'           => '#1A1A05',
    'Théâtre'         => '#1A2A0A',
];

$africaines = [
    'Ivoirien','Ivoirienne','Sénégalais','Sénégalaise',
    'Guinéen','Guinéenne','Malien','Malienne','Camerounais',
    'Camerounaise','Nigérian','Nigériane','Congolais','Congolaise',
    'Togolais','Togolaise','Béninois','Béninoise','Burkinabé',
    'Algérien','Algérienne','Marocain','Marocaine','Tunisien',
    'Tunisienne','Kenyan','Rwandais','Ghanéen','Malgache',
    'Zimbabwéen','Éthiopien','Nigérien','Soudanais'
];

try {
    // En base, l'état d'un exemplaire réservé est 'réservé' (avec accents).
    // Pour le JavaScript, on renvoie le statut simplifié 'reserve'.
    $stmt = $pdo->query("
        SELECT
            l.Id_Livre                                  AS id,
            l.Titre_Livre                               AS titre,
            l.Isbn_Livre                                AS isbn,
            CONCAT(a.Prenom_Auteur,' ',a.Nom_Auteur)   AS auteur,
            c.Genre_Categorie                           AS genre,
            a.Nationalite_Auteur                        AS nationalite,
            YEAR(a.DateNaissance_Auteur)                AS naissance,
            YEAR(a.DateDeces_Auteur)                    AS deces,
            CASE
                WHEN EXISTS (
                    SELECT 1 FROM EXEMPLAIRE e
                    WHERE e.Id_Livre = l.Id_Livre
                      AND e.Etat_Exemplaire = 'disponible'
                ) THEN 'disponible'
                WHEN EXISTS (
                    SELECT 1 FROM EXEMPLAIRE e
                    WHERE e.Id_Livre = l.Id_Livre
                      AND e.Etat_Exemplaire = 'réservé'
                ) THEN 'reserve'
                ELSE 'indisponible'
            END AS statut
        FROM LIVRE l
        JOIN AUTEUR    a ON l.Id_Auteur    = a.Id_Auteur
        JOIN CATEGORIE c ON l.Id_Categorie = c.Id_Categorie
        ORDER BY l.Id_Livre
    ");

    $livres = $stmt->fetchAll();

    foreach ($livres as &$livre) {
        $livre['origine']  = in_array($livre['nationalite'], $africaines) ? 'Africaine' : 'Française';
        $livre['couleur']  = $couleurs[$livre['genre']] ?? '#1B4332';
        $livre['note']     = 4.5;
        $livre['synopsis'] = 'Synopsis non disponible.';
        unset($livre['nationalite']);
    }
    unset($livre);

    echo json_encode($livres, JSON_UNESCAPED_UNICODE);

} catch (PDOException $e) {
    error_log('api/livres.php : ' . $e->getMessage());
    http_response_code(500);
    echo json_encode(['erreur' => 'Erreur serveur.'], JSON_UNESCAPED_UNICODE);
}