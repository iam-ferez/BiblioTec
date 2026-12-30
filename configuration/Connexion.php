<?php
$hote       = 'localhost';
$base       = 'bibliotec';
$login      = 'root';
$motdepasse = '';

try {
    $pdo = new PDO(
        "mysql:host=$hote;dbname=$base;charset=utf8mb4",
        $login,
        $motdepasse,
        [
            PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES   => false,
        ]
    );
} catch (PDOException $e) {
    // On journalise le détail côté serveur, jamais côté client.
    error_log('Connexion BDD impossible : ' . $e->getMessage());
    http_response_code(500);
    die(json_encode(['succes' => false, 'message' => 'Erreur de connexion à la base de données.']));
}