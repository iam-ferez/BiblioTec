
<?php
// Vérifier que l'admin est bien connecté
session_start();
if (!isset($_SESSION['admin_connecte']) || !$_SESSION['admin_connecte']) {
    header('Location: ../index.html');
    exit;
}

require_once '../configuration/Connexion.php';
// Admin connecté (pour l'affichage dans le header)
$admin = $pdo->query("SELECT Prenom_Utilisateur, Nom_Utilisateur FROM UTILISATEUR WHERE Role_Utilisateur = 'admin' LIMIT 1")->fetch(PDO::FETCH_ASSOC);

// ── Statistiques ──────────────────────────────────────────────
$totalLivres = $pdo->query("SELECT COUNT(*) FROM LIVRE")->fetchColumn();
$totalUsers  = $pdo->query("SELECT COUNT(*) FROM UTILISATEUR")->fetchColumn();
$totalResas  = $pdo->query("SELECT COUNT(*) FROM RESERVATION WHERE Statut_Reservation = 'En attente'")->fetchColumn();
$dispos      = $pdo->query("SELECT COUNT(*) FROM EXEMPLAIRE WHERE Etat_Exemplaire = 'disponible'")->fetchColumn();

// ── Liste des réservations ────────────────────────────────────
$reservations = $pdo->query("
    SELECT
        r.Id_Reservation            AS id,
        r.Date_Reservation          AS date_resa,
        r.Limite_Reservation        AS date_retour,
        r.Statut_Reservation        AS statut,
        u.Nom_Utilisateur           AS nom,
        u.Prenom_Utilisateur        AS prenom,
        u.Email_Utilisateur         AS email,
        l.Titre_Livre               AS titre
    FROM RESERVATION r
    JOIN UTILISATEUR u  ON r.Id_Utilisateur  = u.Id_Utilisateur
    JOIN EXEMPLAIRE  e  ON r.Id_Exemplaire   = e.Id_Exemplaire
    JOIN LIVRE       l  ON e.Id_Livre        = l.Id_Livre
    WHERE r.Statut_Reservation = 'En attente'
    ORDER BY r.Date_Reservation DESC
")->fetchAll(PDO::FETCH_ASSOC);
?>
<!DOCTYPE html>
<html lang="fr">
<head>
  <meta charset="UTF-8"/>
  <meta name="viewport" content="width=device-width, initial-scale=1.0"/>
  <title>BiblioTec — Tableau de bord</title>
  <style>
    * { margin:0; padding:0; box-sizing:border-box; }
    body { font-family: Arial, sans-serif; background:#f4f6f9; color:#333; }

    /* ── Header ── */
    header {
      background:#1F4E79; color:#fff;
      padding:16px 32px;
      display:flex; justify-content:space-between; align-items:center;
    }
    header h1 { font-size:1.4rem; }
    header span { font-size:0.9rem; opacity:0.8; }
    .btn-deconnexion {
      background:#C00000; color:#fff;
      border:none; padding:8px 16px;
      border-radius:6px; cursor:pointer; font-size:0.9rem;
    }
    .btn-deconnexion:hover { background:#a00000; }

    /* ── Contenu ── */
    main { max-width:1100px; margin:32px auto; padding:0 16px; }

    /* ── Stats ── */
    .stats {
      display:grid;
      grid-template-columns: repeat(4, 1fr);
      gap:16px; margin-bottom:32px;
    }
    .stat-carte {
      background:#fff; border-radius:10px;
      padding:24px; text-align:center;
      box-shadow:0 2px 8px rgba(0,0,0,0.08);
      border-top:4px solid #1F4E79;
    }
    .stat-carte.verte  { border-top-color:#375623; }
    .stat-carte.orange { border-top-color:#C55A11; }
    .stat-carte.rouge  { border-top-color:#C00000; }
    .stat-nombre { font-size:2.5rem; font-weight:bold; color:#1F4E79; }
    .stat-carte.verte  .stat-nombre { color:#375623; }
    .stat-carte.orange .stat-nombre { color:#C55A11; }
    .stat-carte.rouge  .stat-nombre { color:#C00000; }
    .stat-label { font-size:0.9rem; color:#666; margin-top:6px; }

    /* ── Tableau ── */
    .section-titre {
      font-size:1.2rem; font-weight:bold;
      color:#1F4E79; margin-bottom:16px;
    }
    table {
      width:100%; border-collapse:collapse;
      background:#fff; border-radius:10px;
      overflow:hidden;
      box-shadow:0 2px 8px rgba(0,0,0,0.08);
    }
    thead { background:#1F4E79; color:#fff; }
    th, td { padding:12px 16px; text-align:left; font-size:0.9rem; }
    tbody tr:nth-child(even) { background:#f8f9fb; }
    tbody tr:hover { background:#eef3f8; }
    .badge {
      padding:4px 10px; border-radius:20px;
      font-size:0.8rem; font-weight:bold;
    }
    .badge.attente  { background:#FFF2CC; color:#7d5a00; }
    .badge.confirme { background:#E2EFDA; color:#375623; }
    .vide { text-align:center; padding:40px; color:#999; }
  </style>
</head>
<body>

<header>
  <div>
    <h1>BiblioTec — Tableau de bord</h1>
    <span>Espace administrateur — <?= htmlspecialchars($admin ? $admin['Prenom_Utilisateur'] . ' ' . $admin['Nom_Utilisateur'] : '') ?></span>
  </div>
  <form method="POST" action="deconnexion.php">
    <button class="btn-deconnexion" type="submit">Se déconnecter</button>
  </form>
</header>

<main>

  <!-- Statistiques -->
  <div class="stats">
    <div class="stat-carte">
      <div class="stat-nombre"><?= $totalLivres ?></div>
      <div class="stat-label">Livres au catalogue</div>
    </div>
    <div class="stat-carte verte">
      <div class="stat-nombre"><?= $dispos ?></div>
      <div class="stat-label">Exemplaires disponibles</div>
    </div>
    <div class="stat-carte orange">
      <div class="stat-nombre"><?= $totalResas ?></div>
      <div class="stat-label">Réservations en attente</div>
    </div>
    <div class="stat-carte rouge">
      <div class="stat-nombre"><?= $totalUsers ?></div>
      <div class="stat-label">Utilisateurs inscrits</div>
    </div>
  </div>

  <!-- Tableau des réservations -->
  <p class="section-titre">Réservations en cours</p>

  <?php if (empty($reservations)): ?>
    <div class="vide">Aucune réservation pour le moment.</div>
  <?php else: ?>
  <table>
    <thead>
      <tr>
        <th>#</th>
        <th>Livre</th>
        <th>Utilisateur</th>
        <th>Email</th>
        <th>Date réservation</th>
        <th>Date retour</th>
        <th>Statut</th>
      </tr>
    </thead>
    <tbody>
      <?php foreach ($reservations as $r): ?>
      <tr>
        <td><?= $r['id'] ?></td>
        <td><?= htmlspecialchars($r['titre']) ?></td>
        <td><?= htmlspecialchars($r['prenom'] . ' ' . $r['nom']) ?></td>
        <td><?= htmlspecialchars($r['email']) ?></td>
        <td><?= date('d/m/Y H:i', strtotime($r['date_resa'])) ?></td>
        <td><?= date('d/m/Y', strtotime($r['date_retour'])) ?></td>
        <td>
          <span class="badge <?= $r['statut'] === 'En attente' ? 'attente' : 'confirme' ?>">
            <?= htmlspecialchars($r['statut']) ?>
          </span>
        </td>
        
      </tr>
      <?php endforeach; ?>
    </tbody>
  </table>
  <?php endif; ?>

</main>

</body>
</html>