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
        COALESCE(
            (SELECT Etat_Exemplaire FROM EXEMPLAIRE
             WHERE Id_Livre = l.Id_Livre
             AND Etat_Exemplaire = 'disponible' LIMIT 1),
            (SELECT Etat_Exemplaire FROM EXEMPLAIRE
             WHERE Id_Livre = l.Id_Livre
             AND Etat_Exemplaire = 'reserve' LIMIT 1),
            'indisponible'
        ) AS statut
    FROM LIVRE l
    JOIN AUTEUR    a ON l.Id_Auteur    = a.Id_Auteur
    JOIN CATEGORIE c ON l.Id_Categorie = c.Id_Categorie
    ORDER BY l.Id_Livre
");

$livres = $stmt->fetchAll(PDO::FETCH_ASSOC);

foreach ($livres as &$livre) {
    $livre['origine']  = in_array($livre['nationalite'], $africaines) ? 'Africaine' : 'Française';
    $livre['couleur']  = $couleurs[$livre['genre']] ?? '#1B4332';
    $livre['note']     = 4.5;
    $livre['synopsis'] = 'Synopsis non disponible.';
    unset($livre['nationalite']);
}

echo json_encode($livres, JSON_UNESCAPED_UNICODE);

